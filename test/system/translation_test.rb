require "application_system_test_case"
require "net/http"

class TranslationTest < ApplicationSystemTestCase
  setup do
    @previous_forgery_protection = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    @previous_key = ENV["GOOGLE_TRANSLATE_API_KEY"]
    ENV["GOOGLE_TRANSLATE_API_KEY"] = "translation-system-test"
    TranslationsController::TRANSLATION_CACHE.clear
    TranslationsController::RATE_LIMIT_STORE.clear
    original_start = @original_start = Net::HTTP.method(:start)
    http = Object.new
    http.define_singleton_method(:request) do |request|
      payload = JSON.parse(request.body)
      spanish = {
        "First name can't be blank" => "El nombre es obligatorio",
        "Alumni record created" => "Registro de exalumno creado",
        "Save" => "Guardar",
        "Are you sure?" => "¿Está seguro?"
      }
      texts = payload.fetch("q").map { |text| spanish.fetch(text.strip) { "ES: #{text.strip}" } }
      response = Net::HTTPOK.new("1.1", "200", "OK")
      body = { data: { translations: texts.map { |text| { translatedText: text } } } }.to_json
      response.define_singleton_method(:body) { body }
      response
    end
    Net::HTTP.define_singleton_method(:start) do |*args, **options, &block|
      if args.first == "translation.googleapis.com"
        block.call(http)
      else
        original_start.call(*args, **options, &block)
      end
    end
    @capture_script = page.driver.browser.execute_cdp("Page.addScriptToEvaluateOnNewDocument", source: <<~JS).fetch("identifier")
      window.translationRequests = [];
      const originalFetch = window.fetch;
      window.fetch = function(url, options) {
        if (new URL(url, location.href).pathname === "/translate") {
          window.translationRequests.push(JSON.parse(options.body));
        }
        return originalFetch.apply(this, arguments);
      };
    JS
    mock_google_auth(users(:manager))
    visit login_path
    click_button "Sign in with Google"
    assert_current_path alumni_path
  end

  teardown do
    ActionController::Base.allow_forgery_protection = @previous_forgery_protection
    page.driver.browser.execute_cdp("Page.removeScriptToEvaluateOnNewDocument", identifier: @capture_script) if @capture_script
    Net::HTTP.define_singleton_method(:start, @original_start) if @original_start
    ENV["GOOGLE_TRANSLATE_API_KEY"] = @previous_key
    TranslationsController::TRANSLATION_CACHE.clear
    TranslationsController::RATE_LIMIT_STORE.clear
  end

  test "US-17 0.1 0.3 0.6 preference survives navigation and sign-in and English restores originals" do
    assert_selectable_languages
    choose_spanish
    find("a[href='#{help_path}']", match: :first).click
    assert_selector "html[lang='es']", visible: :all
    assert_selector "h1", text: "ES: Help guide"
    find("form[action='#{logout_path}'] button").click
    assert_current_path login_path
    assert_selector "html[lang='es']", visible: :all
    page.execute_script("sessionStorage.clear(); localStorage.clear()")
    visit login_path
    assert_selector "html[lang='es']", visible: :all
    find("form[action='/auth/google_oauth2'] button").click
    assert_current_path alumni_path
    assert_selector "html[lang='es']", visible: :all
    assert_selector "h1", text: "ES: Alumni directory"
    select "English", from: "language-select"
    assert_selector "html[lang='en'][dir='ltr']", visible: :all
    assert_selector "h1", exact_text: "Alumni directory"
    assert_button "Search"
    visit help_path
    assert_selector "h1", exact_text: "Help guide"
    assert_selector "html[lang='en']", visible: :all
  end

  test "US-17 0.2 0.5 validation errors buttons and confirmations use the selected language" do
    visit new_alumnus_path
    choose_spanish
    fill_in "alumnus_last_name", with: "Synthetic"
    click_button "Guardar"
    assert_selector "[role='alert']", text: "El nombre es obligatorio"
    assert_selector "html[lang='es']", visible: :all
    fill_in "alumnus_first_name", with: "Translation"
    click_button "Guardar"
    assert_current_path alumni_path
    assert_selector "[role='status']", text: "Registro de exalumno creado"
    record = Alumnus.find_by!(first_name: "Translation", last_name: "Synthetic")
    visit alumnus_path(record)
    assert_selector "html[lang='es']", visible: :all
    assert_selector "form[data-turbo-confirm='¿Está seguro?']"
    select "English", from: "language-select"
    assert_selector "form[data-turbo-confirm='Are you sure?']"
  end

  test "US-17 0.4 browser payloads exclude personal data on directory profile and removed views" do
    record = alumni(:amir)
    record.update!(first_name: "PrivateAlumniGiven", last_name: "PrivateAlumniFamily")
    users(:manager).update!(first_name: "PrivateManagerGiven", last_name: "PrivateManagerFamily")
    visit alumni_path
    private_values = [ record.first_name, record.last_name, users(:manager).first_name, users(:manager).last_name ]
    private_values += record.contact_methods.pluck(:contact_value)
    private_values += record.alumni_positions.includes(:isa_position).map { |position| position.isa_position.title }
    choose_spanish
    assert_private_values_absent(private_values, "Alumni directory")
    visit alumnus_path(record)
    assert_selector "html[lang='es']", visible: :all
    assert_selector "h1", exact_text: record.full_name
    assert_private_values_absent(private_values, "Alumni details")
    record.update!(deleted_at: Time.current, deleted_by_user: users(:manager))
    visit deleted_alumni_path
    assert_selector "html[lang='es']", visible: :all
    assert_private_values_absent(private_values, "Recently deleted")
    visit alumnus_path(record)
    assert_selector "html[lang='es']", visible: :all
    assert_private_values_absent(private_values, "This record is deleted.")
  end

  private

  def choose_spanish
    select "Español (Spanish)", from: "language-select"
    assert_selector "html[lang='es']", visible: :all
  end

  def assert_selectable_languages
    assert_selector "#language-select option[value='en']", visible: :all
    assert_selector "#language-select option[value='es']", visible: :all
    assert_selector "#language-select option[value='zh-CN']", visible: :all
    assert_selector "#language-select option[value='zh-TW']", visible: :all
  end

  def assert_private_values_absent(values, public_text)
    texts = page.evaluate_script("window.translationRequests.flatMap(request => request.texts)").map(&:strip)
    assert_includes texts, public_text
    values.each do |value|
      refute texts.any? { |text| text.include?(value) }, "Personal value appeared in translation payload"
    end
  end
end
