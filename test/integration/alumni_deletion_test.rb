# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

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

  test "US-07 AC 0.4 0.5 0.6 removal stays hidden without destroying any information" do
    name = @record.full_name
    details = @record.attributes.except("deleted_at", "deleted_by_user_id", "updated_at", "updated_by_user_id")
    contacts = @record.contact_methods.order(:id).map(&:attributes)
    positions = @record.alumni_positions.order(:id).map(&:attributes)
    freeze_time do
      assert_no_difference [ "Alumnus.count", "ContactMethod.count", "AlumniPosition.count", "User.count", "IsaPosition.count" ] do
        delete alumnus_path(@record)
      end
      assert_equal Time.current, @record.reload.deleted_at
    end
    assert_redirected_to alumni_path
    assert_equal users(:manager), @record.deleted_by_user
    assert_equal users(:manager), @record.updated_by_user
    assert_equal details, @record.attributes.except("deleted_at", "deleted_by_user_id", "updated_at", "updated_by_user_id")
    assert_equal contacts, @record.contact_methods.reload.order(:id).map(&:attributes)
    assert_equal positions, @record.alumni_positions.reload.order(:id).map(&:attributes)
    follow_redirect!
    assert_select "a[href=?]", alumnus_path(@record), count: 0
    get alumni_path, params: { q: name }
    assert_select ".empty-state", text: "No alumni found"
    get alumni_path
    assert_select "a[href=?]", alumnus_path(@record), count: 0
    get alumnus_path(@record)
    assert_response :success
    assert_select "h1", text: name
    assert_select "button", text: "Restore"
    assert_select "button", text: "Delete", count: 0
    assert_select "a[href=?]", edit_alumnus_path(@record), count: 0
    assert_select "time[datetime=?]", @record.deleted_at.iso8601
  end

  test "US-07 AC 0.7 neither record owners nor other members can delete" do
    [ users(:member), users(:unlinked_member) ].each do |user|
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

  test "missing and wrong-state removal or restoration returns not found without mutation" do
    delete alumnus_path(0)
    assert_response :not_found
    patch restore_alumnus_path(0)
    assert_response :not_found
    original = @record.attributes
    patch restore_alumnus_path(@record)
    assert_response :not_found
    assert_equal original, @record.reload.attributes
    @record.remove!(by: users(:manager))
    removed = @record.attributes
    delete alumnus_path(@record)
    assert_response :not_found
    assert_equal removed, @record.reload.attributes
  end

  test "US-07 AC 0.8 managers see recently deleted records with remover time and newest first" do
    other = alumni(:name_only)
    first_removal = Time.zone.local(2026, 9, 27, 10)
    second_removal = first_removal + 1.day
    travel_to(first_removal) { @record.remove!(by: users(:manager)) }
    travel_to(second_removal) { other.remove!(by: users(:manager)) }
    get alumni_path
    assert_select "a[href=?]", deleted_alumni_path, text: "Recently deleted"
    get deleted_alumni_path
    assert_response :success
    assert_select "tbody a" do |links|
      assert_equal [ other.full_name, @record.full_name ], links.map(&:text)
    end
    assert_select "tbody tr", count: 2 do
      assert_select "td", text: "Maria Manager", count: 2
    end
    assert_select "time[datetime=?]", first_removal.iso8601
    assert_select "time[datetime=?]", second_removal.iso8601
    [ @record, other ].each do |record|
      assert_select "form[action=?]", restore_alumnus_path(record) do
        assert_select "button", text: "Restore"
      end
    end
  end

  test "US-07 AC 0.9 restoring returns the same intact record to directory and search" do
    details = @record.attributes.except("deleted_at", "deleted_by_user_id", "updated_at", "updated_by_user_id")
    contacts = @record.contact_methods.order(:id).map(&:attributes)
    positions = @record.alumni_positions.order(:id).map(&:attributes)
    @record.remove!(by: users(:manager))
    restorer = User.create!(first_name: "Omar", last_name: "Manager", email: "restorer@example.com", role: "manager")
    sign_in_as(restorer)
    assert_no_difference [ "Alumnus.count", "ContactMethod.count", "AlumniPosition.count", "User.count", "IsaPosition.count" ] do
      patch restore_alumnus_path(@record)
    end
    assert_redirected_to alumnus_path(@record)
    @record.reload
    assert_nil @record.deleted_at
    assert_nil @record.deleted_by_user_id
    assert_equal restorer, @record.updated_by_user
    assert_equal details, @record.attributes.except("deleted_at", "deleted_by_user_id", "updated_at", "updated_by_user_id")
    assert_equal contacts, @record.contact_methods.reload.order(:id).map(&:attributes)
    assert_equal positions, @record.alumni_positions.reload.order(:id).map(&:attributes)
    follow_redirect!
    assert_select "h1", text: @record.full_name
    assert_select "button", text: "Delete"
    assert_select "button", text: "Restore", count: 0
    get alumni_path
    assert_select "a[href=?]", alumnus_path(@record), text: @record.full_name
    get alumni_path, params: { q: @record.full_name.upcase }
    assert_select "tbody a[href=?]", alumnus_path(@record), text: @record.full_name, count: 1
    get deleted_alumni_path
    assert_select "a[href=?]", alumnus_path(@record), count: 0
    sign_in_as(users(:member))
    get alumnus_path(@record)
    assert_response :success
    get edit_alumnus_path(@record)
    assert_response :success
  end

  test "US-07 AC 0.10 members cannot list or restore removed records" do
    @record.remove!(by: users(:manager))
    # Sprint 3 US-24: the removed record's own member can no longer sign in at all.
    sign_in_as(users(:member))
    assert_redirected_to login_path
    patch restore_alumnus_path(@record)
    assert_redirected_to login_path
    assert @record.reload.removed?
    [ users(:unlinked_member) ].each do |user|
      sign_in_as(user)
      get alumni_path
      assert_select "a[href=?]", deleted_alumni_path, count: 0
      get deleted_alumni_path
      assert_response :forbidden
      assert_select "h1", text: "Not permitted"
      original = @record.reload.attributes
      assert_no_difference [ "Alumnus.count", "ContactMethod.count", "AlumniPosition.count" ] do
        patch restore_alumnus_path(@record)
      end
      assert_response :forbidden
      assert_select "h1", text: "Not permitted"
      assert_equal original, @record.reload.attributes
    end
  end

  test "removed records are invisible to nonmanagers and cannot be edited by any role" do
    @record.remove!(by: users(:manager))
    [ users(:manager), users(:unlinked_member) ].each do |user|
      sign_in_as(user)
      unless user.manager?
        get alumnus_path(@record)
        assert_response :not_found
        get alumni_path, params: { q: @record.full_name }
        assert_select ".empty-state", text: "No alumni found"
      end
      get edit_alumnus_path(@record)
      assert_response :not_found
      original = @record.reload.attributes
      patch alumnus_path(@record), params: { alumnus: { first_name: "Changed" } }
      assert_response :not_found
      assert_equal original, @record.reload.attributes
    end
  end

  test "removal metadata cannot be forged through create or ordinary update" do
    metadata = { deleted_at: Time.current, deleted_by_user_id: users(:unlinked_member).id }
    patch alumnus_path(@record), params: { alumnus: metadata.merge(first_name: "Amir Updated") }
    assert_redirected_to alumnus_path(@record)
    assert_nil @record.reload.deleted_at
    assert_nil @record.deleted_by_user_id
    post alumni_path, params: { alumnus: metadata.merge(first_name: "New", last_name: "Graduate") }
    assert_redirected_to alumni_path
    created = Alumnus.find_by!(first_name: "New", last_name: "Graduate")
    assert_nil created.deleted_at
    assert_nil created.deleted_by_user_id
  end

  test "signed-out users cannot list remove or restore records" do
    delete logout_path
    get deleted_alumni_path
    assert_redirected_to login_path
    original = @record.attributes
    delete alumnus_path(@record)
    assert_redirected_to login_path
    patch restore_alumnus_path(@record)
    assert_redirected_to login_path
    assert_equal original, @record.reload.attributes
  end
end
