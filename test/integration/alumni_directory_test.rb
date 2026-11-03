# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

require "test_helper"

class AlumniDirectoryTest < ActionDispatch::IntegrationTest
  test "US02 0.1 and 0.2 directory includes every alumnus ordered by last then first name" do
    manager = users(:manager)
    Alumnus.create!(first_name: "Aaron", last_name: "Alum", graduation_year: 2023,
      created_by_user: manager, updated_by_user: manager)
    sign_in_as(manager)

    get alumni_path

    assert_response :success
    assert_select ".directory-table tbody tr" do |rows|
      assert_equal [ "Aaron Alum", "Amir Alum", "Nadia Nameonly" ], rows.map { |row| row.at_css("a").text }
      assert_equal [ "2023", "2024", "Not provided" ], rows.map { |row| row.at_css("td").text }
    end
    Alumnus.find_each do |alumnus|
      assert_select ".directory-table a[href=?]", alumnus_path(alumnus), text: alumnus.full_name
    end
  end

  test "US02 0.3 linked record displays all contact methods and ISA position history" do
    alumnus = alumni(:amir)
    alumnus.contact_methods.create!(contact_type: "email", contact_value: "amir.work@example.com")
    alumnus.contact_methods.create!(contact_type: "phone", contact_value: "979-555-0101")
    sign_in_as(users(:unlinked_member))
    get alumni_path
    link = css_select(".directory-table a").find { |element| element.text == alumnus.full_name }

    get link["href"]

    assert_response :success
    assert_select "h1", text: "Amir Alum"
    assert_select "dt", text: "First name"
    assert_select "dd", text: "Amir"
    assert_select "dt", text: "Last name"
    assert_select "dd", text: "Alum"
    assert_select "dd", text: "2024"
    [ "amir@example.com", "amir.work@example.com", "979-555-0100", "979-555-0101" ].each do |value|
      assert_select ".contact-list li", text: /#{Regexp.escape(value)}/
    end
    assert_select ".positions-table tbody tr" do |rows|
      assert_equal [ [ "President", "2022 – 2024" ], [ "Treasurer", "2021 – 2022" ] ],
        rows.map { |row| row.css("th, td").map(&:text) }
    end
  end

  test "US02 0.4 missing optional details are explicitly marked" do
    sign_in_as(users(:manager))

    get alumnus_path(alumni(:name_only))

    assert_response :success
    %w[Email Phone].each do |label|
      term = css_select(".record-details dt").find { |node| node.text == label }
      assert_equal "Not provided", term.next_element.text.strip
    end
    assert_select "section[aria-labelledby=positions-heading] p", text: "Not provided"
  end

  test "US02 0.4 missing position end year is explicitly marked" do
    alumni_positions(:amir_president).update!(end_year: nil)
    sign_in_as(users(:manager))

    get alumnus_path(alumni(:amir))

    assert_select ".positions-table tbody tr" do |rows|
      president = rows.find { |row| row.at_css("th").text == "President" }
      assert_equal [ "2022 – to present" ], president.css("td").map(&:text)
    end
  end

  test "US02 0.5 missing record returns 404 and a working directory link" do
    deleted_id = alumni(:name_only).id
    alumni(:name_only).destroy!
    sign_in_as(users(:manager))

    get alumnus_path(deleted_id)

    assert_response :not_found
    assert_select "h1", text: "Record not found"
    assert_select "main a[href=?]", alumni_path, text: "Back to Directory"
    get alumni_path
    assert_response :success
  end

  test "US02 0.6 members have read only directory and other people's record navigation" do
    sign_in_as(users(:unlinked_member))

    [ alumni_path, alumnus_path(alumni(:amir)) ].each do |path|
      get path
      assert_response :success
      assert_select "nav", text: /Member/
      assert_no_record_mutation_controls
    end
  end

  test "signed out directory and direct record links require login" do
    [ alumni_path, alumnus_path(alumni(:amir)) ].each do |path|
      get path
      assert_redirected_to login_path
      assert_select ".directory-table, .record-details", count: 0
    end
  end

  test "empty directory has a clear empty state" do
    Alumnus.destroy_all
    sign_in_as(users(:manager))

    get alumni_path

    assert_response :success
    assert_select ".empty-state", text: "No alumni records are available yet."
    assert_select ".directory-table", count: 0
  end

  test "My profile navigation follows removal restoration and account unlinking" do
    profile = alumni(:amir)
    sign_in_as(users(:member))
    get alumni_path
    link = css_select("nav a").find { |element| element.text == "My profile" }
    assert_not_nil link
    get link["href"]
    assert_redirected_to alumnus_path(profile)
    follow_redirect!
    assert_response :success
    assert_select "h1", text: profile.full_name
    assert_select "a[href=?]", edit_alumnus_path(profile), text: "Edit"

    # Sprint 3 US-24: removing the record ends the member's access.
    profile.remove!(by: users(:manager))
    get my_profile_path
    assert_redirected_to login_path

    profile.restore!(by: users(:manager))
    sign_in_as(users(:member))
    get alumni_path
    assert_select "nav a[href=?]", my_profile_path, text: "My profile"
    get my_profile_path
    assert_redirected_to alumnus_path(profile)

    profile.update!(user: nil)
    get alumni_path
    assert_select "nav a[href=?]", my_profile_path, text: "Create my profile"
    get my_profile_path
    assert_response :success
    assert_select "form[action=?][method=post]", my_profile_path
  end

  test "linked managers do not receive member profile navigation" do
    user = users(:manager)
    alumni(:amir).update!(user: user)
    sign_in_as(user)
    get alumni_path
    assert_response :success
    assert_select "nav a", text: "My profile", count: 0
  end

  test "Sprint 3 US-08 every member, linked or not, receives profile navigation" do
    sign_in_as(users(:unlinked_member))
    get alumni_path
    assert_select "nav a[href=?]", my_profile_path, text: "Create my profile"
  end

  private

  def assert_no_record_mutation_controls
    css_select("a, button, input[type=submit]").each do |control|
      label = control["value"] || control.text
      assert_no_match(/\b(?:Add|Edit|Delete)\b/i, label)
    end
  end
end
