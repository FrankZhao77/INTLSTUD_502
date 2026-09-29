# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

require "application_system_test_case"

class AlumniDeletionTest < ApplicationSystemTestCase
  test "US-07 AC 0.1 0.2 0.3 0.4 0.5 0.6 0.8 0.9 cancel preserves and confirmed removal can be restored" do
    record = alumni(:amir)
    name = record.full_name
    manager = users(:manager)
    retained_attributes = record.attributes.except("deleted_at", "deleted_by_user_id", "updated_by_user_id", "updated_at")
    contacts = record.contact_methods.order(:id).map(&:attributes)
    positions = record.alumni_positions.order(:id).map(&:attributes)
    alumni_count = Alumnus.count
    mock_google_auth(manager)
    visit login_path
    click_button "Sign in with Google"
    assert_current_path alumni_path
    assert_selector "h1", text: "Alumni directory"
    assert_button "Sign Out"
    assert_link "Recently deleted"
    visit alumnus_path(record)
    assert_button "Delete"

    dismiss_confirm "Are you sure?" do
      click_button "Delete"
    end
    assert_current_path alumnus_path(record)
    assert_selector "h1", text: name
    assert Alumnus.exists?(record.id)
    assert_not record.reload.removed?
    visit alumnus_path(record)
    assert_selector "h1", text: name

    accept_confirm "Are you sure?" do
      click_button "Delete"
    end
    assert_current_path alumni_path
    assert_text "Alumni record removed. You can restore it from Recently deleted."
    assert_no_link name
    assert Alumnus.exists?(record.id)
    assert record.reload.removed?
    assert_equal manager.id, record.deleted_by_user_id
    assert_equal alumni_count, Alumnus.count
    fill_in "Search by name", with: name
    click_button "Search"
    assert_text "No alumni found"
    page.refresh
    assert_text "No alumni found"
    assert record.reload.removed?

    click_link "Recently deleted"
    assert_current_path deleted_alumni_path
    assert_selector "h1", text: "Recently deleted"
    within "tbody tr", text: name do
      assert_link name, href: alumnus_path(record)
      assert_text "#{manager.first_name} #{manager.last_name}"
      assert_selector "time[datetime='#{record.deleted_at.iso8601}']"
      click_link name
    end
    assert_current_path alumnus_path(record)
    assert_text "Removed on"
    assert_text "by #{manager.first_name} #{manager.last_name}"
    assert_selector "time[datetime='#{record.deleted_at.iso8601}']"
    assert_button "Restore"
    assert_no_link "Edit"
    assert_no_button "Delete"
    assert_retained_profile(record)

    click_link "Back to directory"
    click_link "Recently deleted"
    within "tbody tr", text: name do
      click_button "Restore"
    end
    assert_current_path alumnus_path(record)
    assert_text "Alumni record restored."
    assert_no_text "Removed on"
    assert_no_button "Restore"
    assert_link "Edit"
    assert_button "Delete"
    assert_retained_profile(record)
    assert_not record.reload.removed?
    assert_nil record.deleted_at
    assert_nil record.deleted_by_user_id
    assert_equal manager.id, record.updated_by_user_id
    assert_equal retained_attributes, record.attributes.except("deleted_at", "deleted_by_user_id", "updated_by_user_id", "updated_at")
    assert_equal contacts, record.contact_methods.reload.order(:id).map(&:attributes)
    assert_equal positions, record.alumni_positions.reload.order(:id).map(&:attributes)
    assert_equal alumni_count, Alumnus.count

    click_link "Back to directory"
    assert_link name
    fill_in "Search by name", with: name
    click_button "Search"
    assert_link name
    page.refresh
    assert_link name
    click_link "Recently deleted"
    assert_no_link name
    assert_text "No recently deleted alumni records."
  end

  private

  def assert_retained_profile(record)
    assert_selector "h1", text: record.full_name
    within ".record-details" do
      assert_text record.first_name
      assert_text record.last_name
      assert_text record.graduation_year.to_s
      record.contact_methods.each { |contact| assert_text contact.contact_value }
      assert_text "Primary"
    end
    record.alumni_positions.includes(:isa_position).each do |position|
      within ".positions-table tbody tr", text: position.isa_position.title do
        assert_text position.start_year.to_s
        assert_text position.end_year.to_s
      end
    end
  end
end
