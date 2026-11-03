require "test_helper"

class PositionsHeldTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:manager))
    @record = alumni(:amir)
  end

  test "US-16 0.1 position titles are free text on new and edit forms and any title saves" do
    [ new_alumnus_path, edit_alumnus_path(@record) ].each do |path|
      get path
      assert_response :success
      assert_select '.position-row input[type="text"][name*="[title]"][translate="no"]'
      assert_select ".position-row select", count: 0
    end

    assert_difference "AlumniPosition.count", 1 do
      patch alumnus_path(@record), params: { alumnus: { alumni_positions_attributes: [
        { title: "  Director   of Cultural Night ", start_year: 2024 }
      ] } }
    end
    assert_redirected_to alumnus_path(@record)
    follow_redirect!
    assert_select '.positions-table th[translate="no"]', text: "Director of Cultural Night"
  end

  test "US-16 0.8 manager corrects a misspelled title on the same history entry" do
    term = @record.alumni_positions.create!(title: "Presdent", start_year: 2026)
    assert_no_difference "AlumniPosition.count" do
      patch alumnus_path(@record), params: { alumnus: { alumni_positions_attributes: [
        { id: term.id, title: "President" }
      ] } }
    end
    assert_redirected_to alumnus_path(@record)
    assert_equal "President", term.reload.title
  end

  test "US-16 a case-only correction and a case-only repeated term both save" do
    term = @record.alumni_positions.create!(title: "vice president", start_year: 2026)
    patch alumnus_path(@record), params: { alumnus: { alumni_positions_attributes: [
      { id: term.id, title: "Vice President" }
    ] } }
    assert_equal "Vice President", term.reload.title

    assert_difference "AlumniPosition.count", 1 do
      patch alumnus_path(@record), params: { alumnus: { alumni_positions_attributes: [
        { title: "VICE PRESIDENT", start_year: 2026 }
      ] } }
    end
    assert_redirected_to alumnus_path(@record)
  end

  test "identical title and start histories survive creation editing removal and export independently" do
    [ 2025 ].each do |start_year|
      assert_difference "AlumniPosition.count", 2 do
        post alumni_path, params: { alumnus: {
          first_name: "Repeated", last_name: "Dated",
          alumni_positions_attributes: [
            { title: "President", start_year: start_year, end_year: 2026 },
            { title: "President", start_year: start_year, end_year: 2027 }
          ]
        } }
      end
      assert_redirected_to alumni_path
      record = Alumnus.order(:id).last
      first, second = record.alumni_positions.order(:id).to_a
      assert_not_equal first.id, second.id
      assert_equal [ 2026, 2027 ], [ first.end_year, second.end_year ]
      get alumnus_path(record)
      assert_select '.positions-table th[translate="no"]', text: "President", count: 2

      get export_alumni_path
      assert_response :success
      assert_includes response.body, "President (#{first.years_held}); President (#{second.years_held})"

      assert_no_difference "AlumniPosition.count" do
        patch alumnus_path(record), params: { alumnus: { alumni_positions_attributes: [
          { id: first.id, end_year: 2028 }
        ] } }
      end
      assert_redirected_to alumnus_path(record)
      assert_equal 2028, first.reload.end_year
      assert_equal 2027, second.reload.end_year

      assert_difference "AlumniPosition.count", -1 do
        patch alumnus_path(record), params: { alumnus: { alumni_positions_attributes: [
          { id: first.id, _destroy: "1" }
        ] } }
      end
      assert_redirected_to alumnus_path(record)
      assert_not AlumniPosition.exists?(first.id)
      assert_equal [ [ second.id, "President", start_year, 2027 ] ],
        record.reload.alumni_positions.pluck(:id, :title, :start_year, :end_year)
    end
  end

  test "US-16 a start year without a title is rejected" do
    assert_no_difference "AlumniPosition.count" do
      patch alumnus_path(@record), params: { alumnus: { alumni_positions_attributes: [
        { title: "   ", start_year: 2026 }
      ] } }
    end
    assert_response :unprocessable_entity
    assert_select '[role="alert"]', text: /title can't be blank/i
  end

  test "US-16 0.2 0.3 linked owner saves multiple and repeated terms with optional end years" do
    sign_in_as(users(:member))
    assert_difference "AlumniPosition.count", 2 do
      patch alumnus_path(@record), params: { alumnus: { alumni_positions_attributes: [
        { title: "President", start_year: 2025, end_year: 2026 },
        { title: "President", start_year: 2027, end_year: "" }
      ] } }
    end
    assert_redirected_to alumnus_path(@record)
    assert_equal [ [ 2022, 2024 ], [ 2025, 2026 ], [ 2027, nil ] ],
      @record.alumni_positions.where(title: "President").order(:start_year).pluck(:start_year, :end_year)
    follow_redirect!
    assert_select '.positions-table th[translate="no"]', text: "President", count: 3
    assert_select ".positions-table tbody tr", text: /President\s+2027 – to present/
  end

  test "manager creation rejects title-only and end-only positions atomically" do
    [ "", "2024" ].each do |end_year|
      assert_no_difference [ "Alumnus.count", "AlumniPosition.count" ] do
        post alumni_path, params: { alumnus: {
          first_name: "Sample", last_name: "Graduate",
          alumni_positions_attributes: [ { title: "President", start_year: "", end_year: end_year } ]
        } }
      end
      assert_response :unprocessable_entity
      assert_select '[role="alert"]', text: /Start year is required/i
      assert_select 'input[name*="[title]"][value="President"]'
    end
  end

  test "manager and member additions reject missing starts and ignore empty rows" do
    [ users(:manager), users(:member) ].each do |user|
      sign_in_as(user)
      [ "", "2024" ].each do |end_year|
        assert_no_difference "AlumniPosition.count" do
          patch alumnus_path(@record), params: { alumnus: {
            first_name: "Unsaved",
            alumni_positions_attributes: [ { title: "New term", start_year: "", end_year: end_year } ]
          } }
        end
        assert_response :unprocessable_entity
        assert_select '[role="alert"]', text: /Start year is required/i
        assert_equal "Amir", @record.reload.first_name
      end
      assert_no_difference "AlumniPosition.count" do
        patch alumnus_path(@record), params: { alumnus: {
          alumni_positions_attributes: [ { title: "", start_year: "", end_year: "" } ]
        } }
      end
      assert_redirected_to alumnus_path(@record)
    end
  end

  test "legacy history survives unrelated edits but requires a start when edited" do
    legacy = insert_legacy_position(@record, title: "Legacy", end_year: 2020)
    [ users(:manager), users(:member) ].each do |user|
      sign_in_as(user)
      patch alumnus_path(@record), params: { alumnus: {
        profession: "Engineer",
        alumni_positions_attributes: [ { id: legacy.id, title: "Legacy", start_year: "", end_year: "2020" } ]
      } }
      assert_redirected_to alumnus_path(@record)
      assert_nil legacy.reload.start_year
      patch alumnus_path(@record), params: { alumnus: {
        profession: "Unsaved",
        alumni_positions_attributes: [ { id: legacy.id, title: "Corrected", start_year: "", end_year: "2020" } ]
      } }
      assert_response :unprocessable_entity
      assert_select '[role="alert"]', text: /Start year is required/i
      assert_equal "Legacy", legacy.reload.title
      assert_equal "Engineer", @record.reload.profession
    end
    patch alumnus_path(@record), params: { alumnus: {
      alumni_positions_attributes: [ { id: legacy.id, title: "Corrected", start_year: "2019" } ]
    } }
    assert_redirected_to alumnus_path(@record)
    assert_equal [ "Corrected", 2019 ], legacy.reload.attributes.values_at("title", "start_year")
  end

  test "US-16 0.4 0.5 invalid years reject updates atomically and keep form values" do
    term = alumni_positions(:amir_president)
    original = term.attributes
    [ [ "", "2024", /Start year is required/i ],
      [ "invalid", "2024", /Start year is not a number/i ],
      [ "2025", "2024", /End year must be greater than or equal to 2025/i ] ].each do |start_year, end_year, message|
      patch alumnus_path(@record), params: { alumnus: {
        first_name: "Unsaved",
        alumni_positions_attributes: [ { id: term.id, start_year: start_year, end_year: end_year } ]
      } }
      assert_response :unprocessable_entity
      assert_select '[role="alert"]', text: message
      assert_select 'input[name*="[end_year]"][value="2024"]'
      assert_equal original, term.reload.attributes
      assert_equal "Amir", @record.reload.first_name
    end
  end

  test "US-16 0.6 removing one repeated term preserves the others on the record page" do
    removed = alumni_positions(:amir_president)
    retained = @record.alumni_positions.create!(title: removed.title, start_year: 2026)
    assert_difference "AlumniPosition.count", -1 do
      patch alumnus_path(@record), params: { alumnus: {
        alumni_positions_attributes: [ { id: removed.id, _destroy: "1" } ]
      } }
    end
    assert_redirected_to alumnus_path(@record)
    assert_not AlumniPosition.exists?(removed.id)
    assert AlumniPosition.exists?(retained.id)
    follow_redirect!
    assert_select ".positions-table tbody tr", text: /President\s+2022 – 2024/, count: 0
    assert_select ".positions-table tbody tr", text: /President\s+2026 – to present/, count: 1
  end

  test "a legacy yearless entry can be removed without supplying a year" do
    sign_in_as(users(:member))
    legacy = insert_legacy_position(@record, title: "Legacy")
    retained = @record.alumni_positions.where.not(id: legacy.id).order(:id).map(&:attributes)
    assert_difference "AlumniPosition.count", -1 do
      patch alumnus_path(@record), params: { alumnus: {
        alumni_positions_attributes: [ { id: legacy.id, title: "Legacy", start_year: "", _destroy: "1" } ]
      } }
    end
    assert_redirected_to alumnus_path(@record)
    assert_not AlumniPosition.exists?(legacy.id)
    assert_equal retained, @record.alumni_positions.reload.order(:id).map(&:attributes)
  end

  test "US-16 0.7 shows newest start first with stable saved-entry order for ties" do
    president = @record.alumni_positions.create!(title: "President", start_year: 2025)
    treasurer = @record.alumni_positions.create!(title: "Treasurer", start_year: 2025, end_year: 2026)
    untimed = insert_legacy_position(@record, title: "Cultural liaison")
    end_only = insert_legacy_position(@record, title: "Secretary", end_year: 2030)
    get alumnus_path(@record)
    assert_select ".positions-table tbody tr" do |rows|
      assert_equal [
        [ president.title, "2025 – to present" ],
        [ treasurer.title, "2025 – 2026" ],
        [ "President", "2022 – 2024" ],
        [ "Treasurer", "2021 – 2022" ],
        [ untimed.title, "" ],
        [ end_only.title, "2030" ]
      ], rows.map { |row| row.css("th, td").map(&:text) }
    end
  end
end
