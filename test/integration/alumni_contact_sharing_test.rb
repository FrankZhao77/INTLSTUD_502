# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.
require "test_helper"
require "csv"

class AlumniContactSharingTest < ActionDispatch::IntegrationTest
  setup do
    @record = alumni(:amir)
    @email = @record.contact_methods.find_by!(contact_type: "email").contact_value
    @phone = @record.contact_methods.find_by!(contact_type: "phone").contact_value
    @other_member = User.create!(email: "other-member@example.com", first_name: "Other", last_name: "Member", role: "member")
  end

  test "US-22 0.1 0.2 the option is on by default and appears when creating or editing" do
    assert Alumnus.new.share_contact_info?

    sign_in_as(users(:member))
    get edit_alumnus_path(@record)
    assert_select 'input[type="checkbox"][name="alumnus[share_contact_info]"][checked]'
    assert_select "label", text: "Share my contact information with other members"

    sign_in_as(users(:manager))
    get new_alumnus_path
    assert_select 'input[type="checkbox"][name="alumnus[share_contact_info]"][checked]'
    assert_select "label", text: "Share this person's contact information with other members"
  end

  test "US-22 0.2 the owner turns sharing off and on and it applies on save" do
    sign_in_as(users(:member))
    patch alumnus_path(@record), params: { alumnus: { share_contact_info: "0" } }
    assert_redirected_to alumnus_path(@record)
    assert_not @record.reload.share_contact_info?
    assert_hidden_from_other_member

    sign_in_as(users(:member))
    patch alumnus_path(@record), params: { alumnus: { share_contact_info: "1" } }
    assert @record.reload.share_contact_info?
    sign_in_as(@other_member)
    get alumnus_path(@record)
    assert_includes response.body, @email
    assert_includes response.body, @phone
    assert_select "dd", text: "Not shared", count: 0
  end

  test "US-22 0.3 other members see Not shared and the rest of the record, and no contact values" do
    @record.update!(share_contact_info: false, nationality: "Canada", profession: "Engineer")
    assert_hidden_from_other_member
    assert_includes response.body, @record.full_name
    assert_includes response.body, "Canada"
    assert_includes response.body, "Engineer"
    assert_select ".positions-table tbody tr", minimum: 1
    assert_select "dt", text: "Contact sharing", count: 0
  end

  test "US-22 0.3 a blank contact does not reveal that nothing was saved" do
    @record.update!(share_contact_info: false)
    @record.contact_methods.where(contact_type: "phone").destroy_all
    assert_hidden_from_other_member
  end

  test "US-22 0.4 managers and the owner still see contact details when sharing is off" do
    @record.update!(share_contact_info: false)
    [ users(:manager), users(:member) ].each do |viewer|
      sign_in_as(viewer)
      get alumnus_path(@record)
      assert_includes response.body, @email
      assert_includes response.body, @phone
      assert_select "dd", text: "Not shared", count: 0
    end
  end

  test "US-22 0.5 the owner's record page shows their choice" do
    sign_in_as(users(:member))
    get alumnus_path(@record)
    assert_select "dt", text: "Contact sharing"
    assert_select "dd", text: "Shared with other members"

    @record.update!(share_contact_info: false)
    get alumnus_path(@record)
    assert_select "dd", text: "Not shared with other members"
  end

  test "US-22 a member cannot change another person's sharing choice" do
    sign_in_as(@other_member)
    patch alumnus_path(@record), params: { alumnus: { share_contact_info: "0" } }
    assert_response :forbidden
    assert @record.reload.share_contact_info?
  end

  test "US-21 0.3 the manager export includes people who chose not to share" do
    @record.update!(share_contact_info: false)
    sign_in_as(users(:manager))
    get export_alumni_path
    rows = CSV.parse(response.body.dup.force_encoding("UTF-8").delete_prefix("﻿"), headers: true)
    assert_equal @email, rows.find { |row| row["Name"] == @record.full_name }["Email"]
  end

  private

  def assert_hidden_from_other_member
    sign_in_as(@other_member)
    get alumnus_path(@record)
    assert_response :success
    assert_not_includes response.body, @email
    assert_not_includes response.body, @phone
    assert_select "dd", text: "Not shared", count: 2
  end
end
