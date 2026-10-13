require "test_helper"

class TranslationLanguagesTest < ActionDispatch::IntegrationTest
  setup do
    @previous_key = ENV.delete("GOOGLE_TRANSLATE_API_KEY")
    TranslationsController::RATE_LIMIT_STORE.clear
  end

  teardown do
    ENV["GOOGLE_TRANSLATE_API_KEY"] = @previous_key
    TranslationsController::RATE_LIMIT_STORE.clear
  end

  test "every language offered by the picker passes endpoint validation" do
    get login_path
    assert_response :success
    codes = css_select("#language-select option").map { |option| option["value"] }

    assert_includes codes, "zh-CN"
    assert_includes codes, "zh-TW"
    assert_not_includes codes, "zh"
    assert_equal codes.uniq, codes

    codes.reject { |code| code == "en" }.each do |code|
      post translate_path, params: { language: code, texts: [ "Hello" ] }, as: :json
      # Accepted languages reach the missing-key check without calling Google.
      assert_response :service_unavailable, "Picker language #{code} failed validation"
    end
  end
end
