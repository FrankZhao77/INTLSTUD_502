require "test_helper"

class TranslationPrivacyTest < ActionDispatch::IntegrationTest
  test "US-17 0.4 directory and active profile exclude personal values" do
    sign_in_as users(:manager)
    alumnus = alumni(:amir)
    alumnus.update!(nationality: "PrivateCountry", profession: "PrivateProfession")
    get alumni_path
    assert_select "[translate='no']", text: alumnus.full_name
    get alumnus_path(alumnus)
    assert_select "h1[translate='no']", text: alumnus.full_name
    assert_select "[translate='no']", text: alumnus.nationality
    assert_select "[translate='no']", text: alumnus.profession
    alumnus.contact_methods.each do |contact|
      assert_select "[translate='no']", text: contact.contact_value
    end
    alumnus.alumni_positions.each do |position|
      assert_select "[translate='no']", text: position.title
    end
  end

  test "US-17 0.4 deleted profiles exclude both alumnus and removing manager names" do
    manager = users(:manager)
    alumnus = alumni(:amir)
    sign_in_as manager
    delete alumnus_path(alumnus)
    get deleted_alumni_path
    assert_select "[translate='no']", text: alumnus.full_name
    assert_select "[translate='no']", text: "#{manager.first_name} #{manager.last_name}"
    get alumnus_path(alumnus)
    assert_select "h1[translate='no']", text: alumnus.full_name
    assert_select "[translate='no']", text: "#{manager.first_name} #{manager.last_name}"
  end

  test "US-17 0.4 edit and filter fields exclude typed country profession and title" do
    sign_in_as users(:manager)
    get edit_alumnus_path(alumni(:amir))
    %w[nationality profession].each do |field|
      assert_select "input[name='alumnus[#{field}]'][translate='no']"
    end
    assert_select "input[name$='[title]'][translate='no']"
    get alumni_path, params: { q: "PrivateName", country: "PrivateCountry", position: "PrivateTitle" }
    { q: "PrivateName", country: "PrivateCountry", position: "PrivateTitle" }.each do |field, value|
      assert_select "input[name='#{field}'][translate='no'][value='#{value}']"
    end
  end

  test "translation limiter rejects the sixty-first request and expires without sleeping" do
    previous_key = ENV.delete("GOOGLE_TRANSLATE_API_KEY")
    TranslationsController::RATE_LIMIT_STORE.clear
    freeze_time do
      60.times do
        post translate_path, params: { language: "es", texts: [ "Hello" ] }, as: :json
        assert_response :service_unavailable
      end
      post translate_path, params: { language: "es", texts: [ "Hello" ] }, as: :json
      assert_response :too_many_requests
      assert response.parsed_body.fetch("error").present?
      travel 61.seconds
      post translate_path, params: { language: "es", texts: [ "Hello" ] }, as: :json
      assert_response :service_unavailable
    end
  ensure
    ENV["GOOGLE_TRANSLATE_API_KEY"] = previous_key
    TranslationsController::RATE_LIMIT_STORE.clear
  end
end
