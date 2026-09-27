require "test_helper"

class AlumniDeletionTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:manager))
    @record = alumni(:amir)
  end

  test "US-07 AC 0.1 managers see Delete on every record" do
    Alumnus.find_each do |record|
      get alumnus_path(record)
      assert_select "form[action=?]", alumnus_path(record) do
        assert_select "button", text: "Delete"
      end
    end
  end

  test "US-07 AC 0.4 0.5 0.6 delete removes directory and search results permanently" do
    name = @record.full_name
    contact_ids = @record.contact_methods.ids
    position_ids = @record.alumni_positions.ids
    assert_difference "Alumnus.count", -1 do
      assert_no_difference [ "User.count", "IsaPosition.count" ] do
        delete alumnus_path(@record)
      end
    end
    assert_redirected_to alumni_path
    assert_not ContactMethod.exists?(id: contact_ids)
    assert_not AlumniPosition.exists?(id: position_ids)
    assert User.exists?(@record.user_id)
    follow_redirect!
    assert_select "a[href=?]", alumnus_path(@record), count: 0
    get alumni_path, params: { q: name }
    assert_select ".empty-state", text: "No alumni found"
    get alumni_path
    assert_select "a[href=?]", alumnus_path(@record), count: 0
    get alumnus_path(@record)
    assert_response :not_found
    assert_not Alumnus.exists?(@record.id)
  end

  test "US-07 AC 0.7 neither alumni owners nor ISA members can delete" do
    [ users(:alumni_student), users(:isa_member) ].each do |user|
      sign_in_as(user)
      get alumnus_path(@record)
      assert_select "button", text: "Delete", count: 0
      original = @record.attributes
      assert_no_difference [ "Alumnus.count", "ContactMethod.count", "AlumniPosition.count" ] do
        delete alumnus_path(@record)
      end
      assert_response :forbidden
      assert_select "h1", text: "Not permitted"
      assert_equal original, @record.reload.attributes
    end
  end

  test "missing or already deleted alumni return not found" do
    delete alumnus_path(0)
    assert_response :not_found
  end
end
