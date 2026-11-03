# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

require "test_helper"

class AlumniSearchTest < ActionDispatch::IntegrationTest
  setup { sign_in_as(users(:unlinked_member)) }

  test "US-03 AC 0.1 full name returns the matching person" do
    get alumni_path, params: { q: "Amir Alum" }
    assert_response :success
    assert_select "tbody a", text: "Amir Alum", count: 1
    assert_select "tbody a", count: 1
  end

  test "US-03 AC 0.2 partial names return every matching person in directory order" do
    Alumnus.create!(first_name: "Amira", last_name: "Zed", created_by_user: users(:manager), updated_by_user: users(:manager))
    get alumni_path, params: { q: "Amir" }
    assert_select "tbody a" do |links|
      assert_equal [ "Amir Alum", "Amira Zed" ], links.map(&:text)
    end
    assert_select "a", text: "Add Alumni", count: 0
  end

  test "US-03 AC 0.3 search ignores case" do
    get alumni_path, params: { q: "aMiR aLuM" }
    assert_select "tbody a", text: "Amir Alum", count: 1
    assert_select "tbody a", count: 1
  end

  test "US-03 AC 0.4 clearing the query restores the full directory" do
    get alumni_path, params: { q: "Amir" }
    assert_select "a[href=?]", alumni_path, text: "Clear"
    get alumni_path
    assert_select "tbody a" do |links|
      assert_equal [ "Amir Alum", "Nadia Nameonly" ], links.map(&:text)
    end
  end

  test "US-03 AC 0.5 an unmatched query shows the empty state rather than a table" do
    get alumni_path, params: { q: "Missing Person" }
    assert_select "p.empty-state", text: "No alumni found"
    assert_select "table", count: 0
    assert_select "input[name=q][value=?]", "Missing Person"
  end

  test "SQL wildcard characters are searched literally" do
    get alumni_path, params: { q: "%" }
    assert_select "tbody a", count: 0
    get alumni_path, params: { q: "_" }
    assert_select "tbody a", count: 0
  end
end
