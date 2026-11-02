# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

require "test_helper"

class AlumniCreationTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:manager))
  end

  test "manager creates and edits single names with an optional surname" do
    get new_alumnus_path
    assert_select 'input[name="alumnus[first_name]"][required]'
    assert_select 'input[name="alumnus[last_name]"][required]', count: 0
    assert_difference "Alumnus.count", 1 do
      post alumni_path, params: { alumnus: { first_name: "Nadia" } }
    end
    record = Alumnus.order(:id).last
    assert_equal "", record.last_name
    patch alumnus_path(record), params: { alumnus: { first_name: "Corrected", last_name: "" } }
    assert_redirected_to alumnus_path(record)
    assert_equal "Corrected", record.reload.full_name
    patch alumnus_path(record), params: { alumnus: { first_name: " ", last_name: "", profession: "Retained" } }
    assert_response :unprocessable_entity
    assert_select 'input[name="alumnus[profession]"][value="Retained"]'
    assert_equal "Corrected", record.reload.full_name
  end

  test "US-04 AC 0.4 manager can save names without optional children" do
    get new_alumnus_path
    assert_response :success

    assert_difference "Alumnus.count", 1 do
      assert_no_difference [ "ContactMethod.count", "AlumniPosition.count", "User.count" ] do
        post alumni_path, params: { alumnus: names.merge(
          contact_methods_attributes: [ { contact_type: "email", contact_value: "" }, { contact_type: "phone", contact_value: " " } ],
          alumni_positions_attributes: [ { title: "", start_year: "", end_year: "" } ]
        ) }
      end
    end
    assert_redirected_to alumni_path
    record = Alumnus.order(:id).last
    assert_equal "Nadia", record.first_name
    assert_equal "Graduate", record.last_name
    assert_nil record.user_id
    assert_equal users(:manager), record.created_by_user
    assert_equal users(:manager), record.updated_by_user
  end

  test "US-04 AC 0.2 manager saves contacts graduation and multiple terms atomically" do
    assert_difference "Alumnus.count", 1 do
      assert_difference [ "ContactMethod.count", "AlumniPosition.count" ], 2 do
        post alumni_path, params: { alumnus: names.merge(
          graduation_year: "2025",
          contact_methods_attributes: [ { contact_type: "email", contact_value: "nadia@example.com" }, { contact_type: "phone", contact_value: "979-555-0123" } ],
          alumni_positions_attributes: [ term, term.merge(start_year: "2024", end_year: "") ]
        ) }
      end
    end
    assert_redirected_to alumni_path
    record = Alumnus.order(:id).last
    assert_equal 2025, record.graduation_year
    assert_equal [ [ "email", "nadia@example.com" ], [ "phone", "979-555-0123" ] ], record.contact_methods.order(:contact_type).pluck(:contact_type, :contact_value)
    assert_equal [ [ "President", 2022, 2023 ], [ "President", 2024, nil ] ], record.alumni_positions.order(:start_year).pluck(:title, :start_year, :end_year)
  end

  test "US-04 AC 0.5 blank names reject the complete submission" do
    assert_no_creation do
      post alumni_path, params: { alumnus: names.merge(first_name: " ", last_name: "", alumni_positions_attributes: [ term ]) }
    end
    assert_response :unprocessable_entity
  end

  test "US-04 AC 0.6 0.7 invalid email retains entered fields without duplicate contact inputs" do
    assert_no_creation do
      post alumni_path, params: { alumnus: names.merge(
        graduation_year: "2025",
        contact_methods_attributes: [ { contact_type: "email", contact_value: "invalid-email" }, { contact_type: "phone", contact_value: "979-555-0123" } ],
        alumni_positions_attributes: [ term ]
      ) }
    end
    assert_response :unprocessable_entity
    assert_select 'input[name="alumnus[first_name]"][value="Nadia"]'
    assert_select 'input[name="alumnus[last_name]"][value="Graduate"]'
    assert_select 'input[name="alumnus[graduation_year]"][value="2025"]'
    assert_select 'input[name*="[contact_value]"][value="invalid-email"]', count: 1
    assert_select 'input[name*="[contact_value]"][value="979-555-0123"]', count: 1
    assert_select 'input[name*="[start_year]"][value="2022"]'
    assert_select 'input[name*="[end_year]"][value="2023"]'
  end

  test "untitled invalid and duplicate position terms reject all writes" do
    [ [ { start_year: "2022" } ],
      [ { end_year: "2023" } ],
      [ term.merge(start_year: "invalid") ],
      [ term.merge(end_year: "2021") ],
      [ term, term ] ].each do |positions|
      assert_no_creation do
        post alumni_path, params: { alumnus: names.merge(
          contact_methods_attributes: [ { contact_type: "email", contact_value: "nadia@example.com" } ],
          alumni_positions_attributes: positions
        ) }
      end
      assert_response :unprocessable_entity
    end
  end

  test "US-04 AC 0.8 both nonmanager roles are forbidden from opening or submitting creation" do
    [ :member, :unlinked_member ].each do |role|
      sign_in_as(users(role))
      get new_alumnus_path
      assert_response :forbidden
      assert_select "h1", text: "Not permitted"
      assert_select "a[href=?]", alumni_path
      assert_no_creation do
        post alumni_path, params: { alumnus: names }
      end
      assert_response :forbidden
      assert_select "h1", text: "Not permitted"
    end
  end

  test "owner audit and nested ownership injection cannot override manager ownership" do
    post alumni_path, params: { alumnus: names.merge(
      user_id: users(:unlinked_member).id,
      created_by_user_id: users(:unlinked_member).id,
      updated_by_user_id: users(:member).id,
      contact_methods_attributes: [ { contact_type: "email", contact_value: "nadia@example.com", alumnus_id: alumni(:amir).id, is_primary: true } ],
      alumni_positions_attributes: [ term.merge(alumnus_id: alumni(:amir).id) ]
    ) }
    assert_redirected_to alumni_path
    record = Alumnus.order(:id).last
    assert_nil record.user_id
    assert_equal users(:manager), record.created_by_user
    assert_equal users(:manager), record.updated_by_user
    assert_equal record.id, record.contact_methods.sole.alumnus_id
    assert_not record.contact_methods.sole.is_primary?
    assert_equal record.id, record.alumni_positions.sole.alumnus_id
  end

  test "foreign nested ids return not found without altering any record" do
    contact = contact_methods(:amir_email)
    position = alumni_positions(:amir_president)
    original_contact = contact.attributes
    original_position = position.attributes
    [ { contact_methods_attributes: [ { id: contact.id, contact_value: "changed@example.com" } ] },
      { alumni_positions_attributes: [ term.merge(id: position.id, start_year: "2030") ] } ].each do |attributes|
      assert_no_creation do
        post alumni_path, params: { alumnus: names.merge(attributes) }
      end
      assert_response :not_found
      assert_equal original_contact, contact.reload.attributes
      assert_equal original_position, position.reload.attributes
    end
  end

  private

  def names
    { first_name: "Nadia", last_name: "Graduate" }
  end

  def term
    { title: "President", start_year: "2022", end_year: "2023" }
  end

  def assert_no_creation(&block)
    assert_no_difference [ "Alumnus.count", "ContactMethod.count", "AlumniPosition.count", "User.count" ], &block
  end
end
