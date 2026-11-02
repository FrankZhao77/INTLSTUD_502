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
    [ nil, 2025 ].each do |start_year|
      assert_difference "AlumniPosition.count", 2 do
        post alumni_path, params: { alumnus: {
          first_name: "Repeated", last_name: start_year ? "Dated" : "Undated",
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

  test "US-16 0.2 0.3 0.4 manager creates title-only and end-only positions" do
    assert_difference "Alumnus.count", 1 do
      assert_difference "AlumniPosition.count", 2 do
        post alumni_path, params: { alumnus: {
          first_name: "Sample", last_name: "Graduate",
          alumni_positions_attributes: [
            { title: "President", start_year: "", end_year: "" },
            { title: "Treasurer", start_year: "", end_year: "2024" }
          ]
        } }
      end
    end
    record = Alumnus.find_by!(first_name: "Sample", last_name: "Graduate")
    assert_equal [ [ "President", nil, nil ], [ "Treasurer", nil, 2024 ] ],
      record.alumni_positions.order(:id).pluck(:title, :start_year, :end_year)
    get alumnus_path(record)
    assert_select ".positions-table tbody tr" do |rows|
      assert_equal [ [ "President", "" ], [ "Treasurer", "2024" ] ],
        rows.map { |row| row.css("th, td").map(&:text) }
    end
  end

  test "US-16 0.4 0.5 invalid years reject updates atomically and keep form values" do
    term = alumni_positions(:amir_president)
    original = term.attributes
    [ [ "invalid", "2024", /Start year is not a number/i ],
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

  test "US-16 0.7 shows newest start first with stable saved-entry order for ties" do
    president = @record.alumni_positions.create!(title: "President", start_year: 2025)
    treasurer = @record.alumni_positions.create!(title: "Treasurer", start_year: 2025, end_year: 2026)
    untimed = @record.alumni_positions.create!(title: "Cultural liaison")
    end_only = @record.alumni_positions.create!(title: "Secretary", end_year: 2030)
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
