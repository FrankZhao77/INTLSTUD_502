require "test_helper"

class TranslationCacheTest < ActionDispatch::IntegrationTest
  setup do
    @previous_key = ENV["GOOGLE_TRANSLATE_API_KEY"]
    ENV["GOOGLE_TRANSLATE_API_KEY"] = "cache-test-key"
    TranslationsController::TRANSLATION_CACHE.clear
    TranslationsController::RATE_LIMIT_STORE.clear
  end

  teardown do
    ENV["GOOGLE_TRANSLATE_API_KEY"] = @previous_key
    TranslationsController::TRANSLATION_CACHE.clear
    TranslationsController::RATE_LIMIT_STORE.clear
  end

  test "repeated and overlapping batches only translate missing text and preserve order" do
    with_provider(translated_response("Hola", "Mundo"), translated_response("Nuevo")) do |requests|
      translate("es", [ "Hello", "World", "Hello" ])
      assert_response :success
      assert_equal [ "Hola", "Mundo", "Hola" ], response.parsed_body.fetch("translations")

      translate("es", [ "World", "New", "Hello", "World" ])
      assert_response :success
      assert_equal [ "Mundo", "Nuevo", "Hola", "Mundo" ], response.parsed_body.fetch("translations")

      translate("es", [ "New", "Hello" ])
      assert_response :success
      assert_equal [ "Nuevo", "Hola" ], response.parsed_body.fetch("translations")
      assert_equal [ [ "Hello", "World" ], [ "New" ] ], requests.map { |request| request.fetch("q") }
    end
  end

  test "cache entries are isolated by language and exact source text" do
    with_provider(translated_response("Hola"), translated_response("Bonjour"), translated_response(" Hola")) do |requests|
      translate("es", [ "Hello" ])
      assert_response :success
      translate("fr", [ "Hello" ])
      assert_response :success
      assert_equal [ "Bonjour" ], response.parsed_body.fetch("translations")
      translate("es", [ " Hello" ])
      assert_response :success
      assert_equal [ " Hola" ], response.parsed_body.fetch("translations")
      translate("es", [ "Hello" ])
      assert_response :success
      assert_equal [ "Hola" ], response.parsed_body.fetch("translations")
      assert_equal [ "es", "fr", "es" ], requests.map { |request| request.fetch("target") }
      assert_equal [ [ "Hello" ], [ "Hello" ], [ " Hello" ] ], requests.map { |request| request.fetch("q") }
    end
  end

  test "expired translations are fetched again" do
    freeze_time do
      with_provider(translated_response("Hola"), translated_response("Buenas")) do |requests|
        translate("es", [ "Hello" ])
        assert_response :success
        travel 24.hours + 1.second
        translate("es", [ "Hello" ])
        assert_response :success
        assert_equal [ "Buenas" ], response.parsed_body.fetch("translations")
        assert_equal 2, requests.size
      end
    end
  end

  test "provider failures are not cached and do not discard existing hits" do
    failure = Net::HTTPServiceUnavailable.new("1.1", "503", "Unavailable")
    with_provider(translated_response("Hola"), failure, translated_response("Mundo")) do |requests|
      translate("es", [ "Hello" ])
      assert_response :success
      translate("es", [ "Hello", "World" ])
      assert_response :bad_gateway
      translate("es", [ "Hello", "World" ])
      assert_response :success
      assert_equal [ "Hola", "Mundo" ], response.parsed_body.fetch("translations")
      assert_equal [ [ "Hello" ], [ "World" ], [ "World" ] ], requests.map { |request| request.fetch("q") }
    end
  end

  test "incomplete or malformed provider responses never populate the cache" do
    with_provider(translated_response("Hola"), translated_response("Hola", nil), translated_response("Hola", "Mundo")) do |requests|
      translate("es", [ "Hello", "World" ])
      assert_response :bad_gateway
      translate("es", [ "Hello", "World" ])
      assert_response :bad_gateway
      translate("es", [ "Hello", "World" ])
      assert_response :success
      assert_equal [ "Hola", "Mundo" ], response.parsed_body.fetch("translations")
      assert_equal [ [ "Hello", "World" ] ] * 3, requests.map { |request| request.fetch("q") }
    end
  end

  test "cached text does not bypass request limits or disabled translation" do
    with_provider(translated_response("Hola")) do |requests|
      translate("es", [ "Hello" ])
      assert_response :success
      translate("es", [ "Hello" ] * 101)
      assert_response :bad_request
      ENV.delete("GOOGLE_TRANSLATE_API_KEY")
      translate("es", [ "Hello" ])
      assert_response :service_unavailable
      assert_equal 1, requests.size
    end
  end

  private

  def translate(language, texts)
    post translate_path, params: { language: language, texts: texts }, as: :json
  end

  def translated_response(*texts)
    response = Net::HTTPOK.new("1.1", "200", "OK")
    body = { data: { translations: texts.map { |text| { translatedText: text } } } }.to_json
    response.define_singleton_method(:body) { body }
    response
  end

  def with_provider(*responses)
    original_start = Net::HTTP.method(:start)
    requests = []
    http = Object.new
    http.define_singleton_method(:request) do |request|
      requests << JSON.parse(request.body)
      responses.shift || raise("Unexpected Google request")
    end
    connection = ->(*_args, **_options, &block) { block.call(http) }
    Net::HTTP.define_singleton_method(:start, &connection)
    yield requests
  ensure
    Net::HTTP.define_singleton_method(:start, original_start)
  end
end
