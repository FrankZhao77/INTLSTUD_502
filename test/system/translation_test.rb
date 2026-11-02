require "application_system_test_case"
require "net/http"

class TranslationTest < ApplicationSystemTestCase
  # Provider and OAuth are mocked: these tests prove browser mechanics/privacy,
  # not real Spanish quality, provider availability, or a live Google login.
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
    assert_selector "label[for='language-select']", exact_text: "ES: Language:"
    assert_text "ES: Automatic translation by"
    assert_selector "#language-select option[value='es']", exact_text: "Español (Spanish)", visible: :all
    assert_private_values_absent([ "Español (Spanish)", "English" ], "Language:")
    find("a[href='#{help_path}']", match: :first).click
    assert_selector "html[lang='es']", visible: :all
    assert_selector "h1", text: "ES: Help guide"
    find("a[href='#{alumni_path}']", match: :first).click
    assert_selector "html[lang='es']", visible: :all
    visit alumnus_path(alumni(:amir))
    assert_selector "html[lang='es']", visible: :all
    page.refresh
    assert_selector "html[lang='es']", visible: :all
    assert_equal "es", find("#language-select").value
    find("form[action='#{logout_path}'] button").click
    assert_current_path login_path
    assert_selector "html[lang='es']", visible: :all
    page.execute_script("sessionStorage.clear(); localStorage.clear()")
    visit login_path
    assert_selector "html[lang='es']", visible: :all
    find("form[action='/auth/google_oauth2'] button").click
    assert_current_path alumni_path
    assert_selector "html[lang='es']", visible: :all
    assert_selector "h1", text: "ES: Alumni Directory"
    select "English", from: "language-select"
    assert_selector "html[lang='en'][dir='ltr']", visible: :all
    assert_selector "h1", exact_text: "Alumni Directory"
    assert_button "Search"
    assert_selector "label[for='language-select']", exact_text: "Language:"
    assert_text "Automatic translation by"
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
    private_values += record.alumni_positions.map(&:title)
    choose_spanish
    assert_private_values_absent(private_values, "Alumni Directory")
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

  test "US-17 rendered years and filter options stay private while missing and current labels translate" do
    record = alumni(:amir)
    record.update!(graduation_year: 1987)
    record.alumni_positions.destroy_all
    record.alumni_positions.create!(title: "PrivateCurrentTitle", start_year: 1991)
    record.alumni_positions.create!(title: "PrivatePastTitle", start_year: 1992, end_year: 1993)
    record.alumni_positions.create!(title: "PrivateEndOnlyTitle", end_year: 1994)
    record.alumni_positions.create!(title: "PrivateUndatedTitle")
    missing = Alumnus.create!(first_name: "PrivateMissing", last_name: "Year",
      created_by_user: users(:manager), updated_by_user: users(:manager))
    years = %w[1987 1991 1992 1993 1994]

    visit alumni_path
    choose_spanish
    assert_selector "#year option[value='1987']", exact_text: "1987", visible: :all
    assert_selector "#year option[value='']", exact_text: "ES: All years", visible: :all
    within(find("tr", text: record.full_name)) { assert_selector "td", exact_text: "1987" }
    within(find("tr", text: missing.full_name)) { assert_text "ES: Not provided" }
    assert_private_values_absent(years, "Graduation year")
    select "1987", from: "year"
    click_button "ES: Search"
    assert_selector "html[lang='es']", visible: :all
    assert_select "year", selected: "1987"
    assert_link record.full_name
    assert_no_link missing.full_name
    assert_private_values_absent(years, "All years")

    visit alumnus_path(record)
    assert_selector "html[lang='es']", visible: :all
    assert_selector "dd", exact_text: "1987"
    within(find("tr", text: "PrivateCurrentTitle")) { assert_selector "td", exact_text: "1991 – ES: to present" }
    within(find("tr", text: "PrivatePastTitle")) { assert_selector "td", exact_text: "1992 – 1993" }
    within(find("tr", text: "PrivateEndOnlyTitle")) { assert_selector "td", exact_text: "1994" }
    within(find("tr", text: "PrivateUndatedTitle")) { assert_selector "td", exact_text: "" }
    assert_private_values_absent(years, "to present")
    select "English", from: "language-select"
    assert_selector "html[lang='en']", visible: :all
    within(find("tr", text: "PrivateCurrentTitle")) { assert_selector "td", exact_text: "1991 – to present" }
    assert_selector "dd", exact_text: "1987"

    visit alumnus_path(missing)
    choose_spanish
    assert_selector "dt", exact_text: "ES: Graduation year"
    assert_selector "dd", exact_text: "ES: Not provided"
    assert_private_values_absent(years, "Not provided")
  end

  test "US-17 0.2 0.4 0.6 mocked translation includes added rows but never typed values or translated sources" do
    visit new_alumnus_path
    fill_in "alumnus_nationality", with: "PrivateTypedCountry"
    fill_in "alumnus_profession", with: "PrivateTypedProfession"
    fill_in "alumnus_graduation_year", with: "1987"
    choose_spanish
    assert_selector "#position-help", text: "ES: Optional. Type a title for each position."
    assert_selector "label", exact_text: "ES: Graduation year"
    count = all(".position-row").size
    click_button "ES: Add position"
    assert_selector ".position-row", count: count + 1
    row = all(".position-row").last
    within(row) do
      assert_selector "legend", exact_text: "ES: Position history entry"
      assert_selector "label", exact_text: "ES: Position title"
      assert_button "ES: Remove position"
      find("input[name$='[title]']").set("PrivateTypedTitle")
      find("input[name$='[start_year]']").set("1991")
      find("input[name$='[end_year]']").set("1993")
    end
    # A second insertion must not capture the first row's translated labels.
    click_button "ES: Add position"
    assert_selector ".position-row legend", exact_text: "ES: Position history entry", count: count + 2
    assert_private_values_absent(%w[PrivateTypedCountry PrivateTypedProfession PrivateTypedTitle 1987 1991 1993], "Position title")
    texts = page.evaluate_script("window.translationRequests.flatMap(request => request.texts)")
    refute texts.any? { |text| text.strip.start_with?("ES:") }
    assert_field "alumnus_nationality", with: "PrivateTypedCountry"
    assert_field "alumnus_profession", with: "PrivateTypedProfession"
    assert_equal "PrivateTypedTitle", row.find("input[name$='[title]']").value
    assert_field "alumnus_graduation_year", with: "1987"
    assert_equal "1991", row.find("input[name$='[start_year]']").value
    assert_equal "1993", row.find("input[name$='[end_year]']").value
    select "English", from: "language-select"
    assert_selector ".position-row legend", exact_text: "Position history entry", count: count + 2
    assert_selector "html[lang='en'][dir='ltr']", visible: :all
    assert_selector "#position-help", text: "Optional. Type a title for each position."
    assert_field "alumnus_graduation_year", with: "1987"
    assert_equal "1991", row.find("input[name$='[start_year]']").value
    assert_equal "1993", row.find("input[name$='[end_year]']").value
    within(row) { click_button "Remove position" }
    assert_selector ".position-row", count: count + 1
  end

  test "US-17 0.4 mocked translation excludes typed filter values" do
    fill_in "q", with: "PrivateFilterName"
    fill_in "country", with: "PrivateFilterCountry"
    fill_in "position", with: "PrivateFilterTitle"
    choose_spanish
    click_button "ES: Search"
    assert_selector "html[lang='es']", visible: :all
    assert_field "q", with: "PrivateFilterName"
    assert_field "country", with: "PrivateFilterCountry"
    assert_field "position", with: "PrivateFilterTitle"
    assert_private_values_absent(%w[PrivateFilterName PrivateFilterCountry PrivateFilterTitle], "Search by name")
  end

  test "US-17 0.4 mocked translation excludes applicant identity and corrected request name" do
    find("form[action='#{logout_path}'] button").click
    assert_current_path login_path
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(users(:manager),
      uid: "translation-private-applicant",
      info: { email: "private-translation@example.com", name: "PrivateApplicant Original" })
    visit new_access_request_path
    assert_field "access_request_name", with: "PrivateApplicant Original"
    fill_in "access_request_name", with: "PrivateApplicant Corrected"
    choose_spanish
    assert_field "access_request_name", with: "PrivateApplicant Corrected"
    assert_field "access_request_email", with: "private-translation@example.com"
    assert_private_values_absent(
      [ "PrivateApplicant", "private-translation@example.com" ], "Request access")
  end

  test "US-17 0.6 English resets dynamic rows and RTL without a provider call" do
    visit new_alumnus_path
    find("#language-select option[value='ar']").select_option
    assert_selector "html[lang='ar'][dir='rtl']", visible: :all
    click_button "ES: Add position"
    assert_selector ".position-row legend", exact_text: "ES: Position history entry"
    assert_selector "#language-select:not([disabled])"
    request_count = page.evaluate_script("window.translationRequests.length")
    select "English", from: "language-select"
    assert_selector "html[lang='en'][dir='ltr']", visible: :all
    assert_selector ".position-row legend", exact_text: "Position history entry"
    assert_equal request_count, page.evaluate_script("window.translationRequests.length")
    assert_button "Add position"
  end

  test "US-17 provider failure keeps a safe status and English reset makes no request" do
    choose_spanish
    page.execute_script <<~JS
      window.failedTranslationRequests = 0;
      const previousFetch = window.fetch;
      window.fetch = function(url, options) {
        if (new URL(url, location.href).pathname === "/translate") {
          window.failedTranslationRequests += 1;
          return Promise.resolve(new Response("{}", { status: 503 }));
        }
        return previousFetch.apply(this, arguments);
      };
    JS
    find("#language-select option[value='ar']").select_option
    assert_selector "[role='status']", text: "Translation unavailable. Please try again."
    assert_selector "#language-select:not([disabled])"
    assert_selector "html[lang='es']", visible: :all
    assert_selector "h1", exact_text: "ES: Alumni Directory"
    assert_equal 1, page.evaluate_script("window.failedTranslationRequests")
    select "English", from: "language-select"
    assert_selector "html[lang='en']", visible: :all
    assert_selector "h1", exact_text: "Alumni Directory"
    assert_no_text "Translation unavailable. Please try again."
    assert_equal 1, page.evaluate_script("window.failedTranslationRequests")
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
