# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

require "test_helper"

class AlumniEditingTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:manager))
    @record = alumni(:amir)
  end

  test "US-05 AC 0.1 managers see Edit on every record" do
    Alumnus.find_each do |record|
      get alumnus_path(record)
      assert_select "a[href=?]", edit_alumnus_path(record), text: "Edit"
    end
  end

  test "US-05 AC 0.2 edit prefills current details contacts and history" do
    get edit_alumnus_path(@record)
    assert_response :success
    assert_select 'input[name="alumnus[first_name]"][value=?]', @record.first_name
    assert_select 'input[name="alumnus[last_name]"][value=?]', @record.last_name
    assert_select 'input[name="alumnus[graduation_year]"][value=?]', @record.graduation_year.to_s
    @record.contact_methods.each do |contact|
      assert_select 'input[name*="[contact_value]"][value=?]', contact.contact_value
    end
    @record.alumni_positions.each do |term|
      assert_select 'input[name*="[start_year]"][value=?]', term.start_year.to_s
      assert_select "option[selected][value=?]", term.isa_position_id.to_s
    end
  end

  test "US-05 AC 0.3 0.4 0.5 0.6 update same record and display all changed information" do
    contact = contact_methods(:amir_email)
    term = alumni_positions(:amir_president)
    creator = @record.created_by_user_id
    owner = @record.user_id
    assert_no_difference "Alumnus.count" do
      patch alumnus_path(@record), params: { alumnus: {
        first_name: "Updated", last_name: "Graduate", graduation_year: 2026,
        user_id: users(:unlinked_member).id, created_by_user_id: users(:unlinked_member).id,
        updated_by_user_id: users(:unlinked_member).id,
        contact_methods_attributes: { "0" => { id: contact.id, contact_value: "updated@example.com" }, "1" => { contact_type: "phone", contact_value: "979-555-1234" } },
        alumni_positions_attributes: [ { id: term.id, start_year: 2010, end_year: 2011 } ]
      } }
    end
    assert_redirected_to alumnus_path(@record)
    @record.reload
    assert_equal [ "Updated", "Graduate", 2026 ], @record.attributes.values_at("first_name", "last_name", "graduation_year")
    assert_equal creator, @record.created_by_user_id
    assert_equal owner, @record.user_id
    assert_equal users(:manager).id, @record.updated_by_user_id
    assert_equal "updated@example.com", contact.reload.contact_value
    assert_equal [ 2010, 2011 ], [ term.reload.start_year, term.end_year ]
    follow_redirect!
    assert_select "h1", text: "Updated Graduate"
    assert_select "dd", text: "2026"
    assert_select "li", text: /updated@example.com/
    assert_select "li", text: /979-555-1234/
    assert_select ".positions-table tr", text: /President\s+2010 – 2011/
    get alumni_path
    assert_select "a[href=?]", alumnus_path(@record), text: "Updated Graduate", count: 1
    assert_select "tr", text: /Updated Graduate\s+2026/
  end

  test "US-05 AC 0.7 blank names retain previous values and roll back nested deletions" do
    original = @record.attributes
    contact = contact_methods(:amir_email)
    term = alumni_positions(:amir_president)
    assert_no_difference [ "Alumnus.count", "ContactMethod.count", "AlumniPosition.count" ] do
      patch alumnus_path(@record), params: { alumnus: {
        first_name: "", last_name: "",
        contact_methods_attributes: [ { id: contact.id, contact_value: "" } ],
        alumni_positions_attributes: [ { id: term.id, _destroy: "1" } ]
      } }
    end
    assert_response :unprocessable_entity
    assert_select "[role=alert]"
    assert_equal original, @record.reload.attributes
    assert_equal contact.contact_value, contact.reload.contact_value
    assert AlumniPosition.exists?(term.id)
    assert_select "input[type=email]:not([hidden])"
  end

  test "US-05 AC 0.8 members cannot edit records that are not linked to them" do
    [ [ users(:member), alumni(:name_only) ],
      [ users(:unlinked_member), @record ] ].each do |user, record|
      assert_edit_denied(user, record)
    end
    # Sprint 3 US-08: any member linked to a record may edit it; the previous owner may not.
    @record.update!(user: users(:unlinked_member))
    assert_edit_denied(users(:member), @record)
    @record.update!(user: nil)
    assert_edit_denied(users(:member), @record)
  end

  test "US-06 AC 0.1 0.6 0.7 linked alumni can edit only their own record" do
    sign_in_as(users(:member))
    get alumnus_path(@record)
    assert_select "a[href=?]", edit_alumnus_path(@record), text: "Edit"
    get edit_alumnus_path(@record)
    assert_response :success
    patch alumnus_path(@record), params: { alumnus: { first_name: "Amir Updated" } }
    assert_redirected_to alumnus_path(@record)
    assert_equal "Amir Updated", @record.reload.first_name
    assert_equal users(:member), @record.updated_by_user
    assert_edit_denied(users(:member), alumni(:name_only))
  end

  test "clearing saved contacts and removing history persists without empty rows" do
    contact = contact_methods(:amir_email)
    term = alumni_positions(:amir_president)
    patch alumnus_path(@record), params: { alumnus: {
      contact_methods_attributes: [ { id: contact.id, contact_value: "" } ],
      alumni_positions_attributes: [ { id: term.id, _destroy: "1" } ]
    } }
    assert_redirected_to alumnus_path(@record)
    assert_not ContactMethod.exists?(contact.id)
    assert_not AlumniPosition.exists?(term.id)
    assert AlumniPosition.exists?(alumni_positions(:amir_treasurer).id)
  end

  test "foreign child ids cannot move or mutate another alumnus data" do
    other = alumni(:name_only)
    contact = contact_methods(:amir_email)
    term = alumni_positions(:amir_president)
    [ { contact_methods_attributes: [ { id: contact.id, contact_value: "stolen@example.com" } ] },
      { alumni_positions_attributes: [ { id: term.id, _destroy: "1" } ] } ].each do |attributes|
      original = [ other.attributes, contact.attributes, term.attributes ]
      patch alumnus_path(other), params: { alumnus: attributes.merge(first_name: "Changed") }
      assert_response :not_found
      assert_equal original, [ other.reload.attributes, contact.reload.attributes, term.reload.attributes ]
    end
  end

  test "missing records return not found for edit and update" do
    get edit_alumnus_path(0)
    assert_response :not_found
    patch alumnus_path(0), params: { alumnus: { first_name: "Missing" } }
    assert_response :not_found
  end

  private

  def assert_edit_denied(user, record)
    sign_in_as(user)
    original = record.attributes
    get alumnus_path(record)
    assert_select "a[href=?]", edit_alumnus_path(record), count: 0
    get edit_alumnus_path(record)
    assert_response :forbidden
    assert_select "h1", text: "Not permitted"
    patch alumnus_path(record), params: { alumnus: { first_name: "Forbidden" } }
    assert_response :forbidden
    assert_equal original, record.reload.attributes
  end
end
