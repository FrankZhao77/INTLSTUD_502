require "test_helper"

class PositionsHeldTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:manager))
    @record = alumni(:amir)
  end

  test "US-16 0.1 all ISA positions are selectable on new and edit forms without translating titles" do
    custom = IsaPosition.create!(title: "Community Liaison", description: "Coordinates events")
    [ new_alumnus_path, edit_alumnus_path(@record) ].each do |path|
      get path
      assert_response :success
      assert_select '.position-row select[translate="no"]' do |selects|
        selects.each do |select|
          assert_equal IsaPosition.order(:title).pluck(:title), select.css("option").reject { |option| option["value"].blank? }.map(&:text)
          assert_equal custom.title, select.at_css("option[value='#{custom.id}']").text
        end
      end
    end
  end

  test "US-16 0.2 0.3 linked owner saves multiple and repeated terms with optional end years" do
    sign_in_as(users(:alumni_student))
    president = isa_positions(:president)
    assert_difference "AlumniPosition.count", 2 do
      patch alumnus_path(@record), params: { alumnus: { alumni_positions_attributes: [
        { isa_position_id: president.id, start_year: 2025, end_year: 2026 },
        { isa_position_id: president.id, start_year: 2027, end_year: "" }
      ] } }
    end
    assert_redirected_to alumnus_path(@record)
    assert_equal [ [ 2022, 2024 ], [ 2025, 2026 ], [ 2027, nil ] ],
      @record.alumni_positions.where(isa_position: president).order(:start_year).pluck(:start_year, :end_year)
    follow_redirect!
    assert_select '.positions-table th[translate="no"]', text: president.title, count: 3
    assert_select ".positions-table tbody tr", text: /President\s+2027 – to present/
  end

  test "US-16 0.4 missing start year rejects creation and retains selected position" do
    assert_no_difference [ "Alumnus.count", "AlumniPosition.count" ] do
      post alumni_path, params: { alumnus: {
        first_name: "Sample", last_name: "Graduate",
        alumni_positions_attributes: [ { isa_position_id: isa_positions(:president).id, start_year: "" } ]
      } }
    end
    assert_response :unprocessable_entity
    assert_select '[role="alert"]', text: /Start year can't be blank/i
    assert_select "select option[selected][value=?]", isa_positions(:president).id.to_s
    assert_select 'input[name="alumnus[first_name]"][value="Sample"]'
  end

  test "US-16 0.4 0.5 invalid years reject updates atomically and keep form values" do
    term = alumni_positions(:amir_president)
    original = term.attributes
    [ [ "", "2024", /Start year can't be blank/i ],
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
    retained = @record.alumni_positions.create!(isa_position: removed.isa_position, start_year: 2026)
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
    president = @record.alumni_positions.create!(isa_position: isa_positions(:president), start_year: 2025)
    treasurer = @record.alumni_positions.create!(isa_position: isa_positions(:treasurer), start_year: 2025, end_year: 2026)
    get alumnus_path(@record)
    assert_select ".positions-table tbody tr" do |rows|
      assert_equal [
        [ president.isa_position.title, "2025 – to present" ],
        [ treasurer.isa_position.title, "2025 – 2026" ],
        [ "President", "2022 – 2024" ],
        [ "Treasurer", "2021 – 2022" ]
      ], rows.map { |row| row.css("th, td").map(&:text) }
    end
  end
end
