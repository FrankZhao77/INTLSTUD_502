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

    # One choice per row in Google's NMT table; use the existing canonical
    # Chinese/Filipino/Hebrew codes and jv for Javanese, not duplicate aliases.
    # https://docs.cloud.google.com/translate/docs/languages#nmt
    supported_codes = %w[
      ab ace ach af sq alz am ar hy as awa ay az ban bm ba eu btx bts bbc be bem bn
      bew bho bik bs br bg bua yue ca ceb ny zh-CN zh-TW cv co crh hr cs da din dv
      doi dov nl dz en eo et ee fj fil fi fr fr-FR fr-CA fy ff gaa gl lg ka de el
      gn gu ht cnh ha haw he hil hi hmn hu hrx is ig ilo id ga it ja jv kn pam kk
      km cgg rw ktu gom ko kri ku ckb ky lo ltg la lv lij li ln lt lmo luo lb mk
      mai mak mg ms ms-Arab ml mt mi mr chm mni-Mtei min lus mn my nr new ne nso
      no nus oc or om pag pap ps fa pl pt pt-PT pt-BR pa pa-Arab qu rom ro rn ru
      sm sg sa gd sr st crs shn sn scn szl sd si sk sl so es su sw ss sv tg ta tt
      te tet th ti ts tn tr tk ak uk ur ug uz vi cy xh yi yo yua zu
    ]
    assert_equal supported_codes.sort, codes.sort
    assert_includes codes, "zh-CN"
    assert_includes codes, "zh-TW"
    assert_not_includes codes, "zh"
    assert_equal codes.uniq, codes

    codes.reject { |code| code == "en" }.each do |code|
      # Validate each target independently of the separately tested rate limit.
      TranslationsController::RATE_LIMIT_STORE.clear
      post translate_path, params: { language: code, texts: [ "Hello" ] }, as: :json
      # Accepted languages reach the missing-key check without calling Google.
      assert_response :service_unavailable, "Picker language #{code} failed validation"
    end
  end

  test "picker distinguishes right-to-left scripts from related left-to-right languages" do
    get login_path

    rtl_codes = %w[ar ckb dv fa he ms-Arab pa-Arab ps sd ug ur yi]
    options = css_select("#language-select option").reject { |option| option["value"] == "en" }
    options.each do |option|
      expected = rtl_codes.include?(option["value"]) ? "rtl" : "ltr"
      assert_equal expected, option["data-direction"], "Wrong direction for #{option['value']}"
    end
  end

  test "Translation LLM-only targets are rejected without calling Google" do
    %w[ar-SA zh-HK zh-Hans zh-Hant en-US es-419 pa-PK].each do |code|
      post translate_path, params: { language: code, texts: [ "Hello" ] }, as: :json
      assert_response :bad_request
    end
  end
end
