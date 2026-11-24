# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/help_controller.rb.

require "test_helper"

class HelpTest < ActionDispatch::IntegrationTest
  test "signed out visitors can read sign-in help but no role-specific sections" do
    get help_path

    assert_response :success
    assert_select "h1", text: "Help guide"
    assert_select "section#signing-in"
    assert_select "section#requesting-access h2"
    assert_select "section#requesting-access a[href=?]", new_access_request_path
    assert_select "section#language h2"
    assert_select "section#roles"
    assert_select "section#getting-help a[href=?]", "mailto:frankzhao@tamu.edu"
    assert_select "section#browsing, section#adding, section#deleting, section#requests, section#accounts, #your-role", count: 0
    assert_select "header nav a[href=?]", help_path, text: "Help"
    assert_select "section#maintaining section#recovery"
    assert_select "section#maintaining section#sign-in-maintenance"
    assert_select ".guide-contents a[href='#recovery']"
    assert_select ".guide-contents a[href='#sign-in-maintenance']"
    assert_contents_links_resolve
  end

  test "sign-in page links to the guide and explains which account to use" do
    get login_path

    assert_select "header nav a[href=?]", help_path, text: "Help"
    assert_select "details.help-tip summary", text: /Help: Signing in/
    assert_select "details.help-tip a[href=?]", help_path(anchor: "signing-in")
  end

  test "Sprint 3 US-08 members with or without a linked profile see the member sections of the guide" do
    %i[member unlinked_member].each do |fixture|
      sign_in_as(users(fixture))

      get help_path

      assert_response :success
      assert_select "#your-role h2", text: /Member/
      assert_select "section#browsing"
      assert_select "section#searching"
      assert_select "section#viewing"
      assert_select "section#my-profile"
      assert_select "section#editing"
      assert_select "section#requesting-access h2"
      assert_select "section#language h2"
      assert_select "section#adding, section#deleting, section#requests, section#accounts", count: 0
      assert_contents_links_resolve
    end
  end

  test "Sprint 3 US-08 the roles table lists only member and manager" do
    get help_path
    assert_select "section#roles thead th", count: 3
    assert_select "section#roles thead th", text: "Member"
    assert_select "section#roles thead th", text: "Manager"
    assert_select "section#roles", text: /ISA member|Alumni student/, count: 0
  end

  test "managers see record management and account administration" do
    sign_in_as(users(:manager))

    get help_path

    assert_select "#your-role h2", text: /Manager/
    assert_select "section#adding"
    assert_select "section#editing"
    assert_select "section#deleting"
    assert_select "section#accounts"
    assert_select "section#requests h2"
    assert_select "section#requests a[href=?]", access_requests_path
    assert_select "section#accounts a[href=?]", users_path
    assert_select "section#language h2"
    assert_select "section#my-profile", count: 0
    assert_contents_links_resolve
  end

  test "every help tip names its topic and links to a guide section that exists" do
    manager = users(:manager)
    removed = Alumnus.create!(first_name: "Removed", last_name: "Record", created_by_user: manager, updated_by_user: manager)
    removed.remove!(by: manager)
    sign_in_as(manager)
    get help_path
    sections = css_select("section[id]").map { |section| section["id"] }

    [ alumni_path, alumnus_path(alumni(:amir)), alumnus_path(removed), new_alumnus_path,
      edit_alumnus_path(alumni(:amir)), deleted_alumni_path ].each do |path|
      get path
      assert_response :success
      tips = css_select("main details.help-tip")
      assert_not_empty tips, "expected a help tip on #{path}"
      tips.each do |tip|
        assert_match(/\AHelp: \S/, tip.at_css("summary .visually-hidden").text)
        assert_includes sections, tip.at_css("a")["href"].split("#").last
      end
    end
  end

  test "the role help tip in the navigation describes the signed-in role" do
    { unlinked_member: /own linked profile/, member: /own linked profile/, manager: /restore any alumni record/ }.each do |role, summary|
      sign_in_as(users(role))
      get alumni_path
      assert_select "header nav details.help-tip .help-tip-body p", text: summary
    end
  end

  test "member help tips do not point to sections their guide omits" do
    sign_in_as(users(:unlinked_member))
    get help_path
    sections = css_select("section[id]").map { |section| section["id"] }

    [ alumni_path, alumnus_path(alumni(:amir)) ].each do |path|
      get path
      css_select("details.help-tip a").each do |link|
        assert_includes sections, link["href"].split("#").last
      end
    end
  end

  test "export guidance is manager-only but operating instructions are public" do
    sign_in_as(users(:manager))
    get help_path
    assert_select "section#exporting h2"
    assert_select "section#maintaining section#recovery"
    assert_contents_links_resolve

    sign_in_as(users(:member))
    get help_path
    assert_select "section#exporting", count: 0
    assert_select "section#maintaining section#recovery"
    assert_contents_links_resolve
  end

  test "T-14 US-09 members get guidance for sort, filter and the contact-sharing choice" do
    sign_in_as(users(:member))
    get help_path
    assert_select "section#searching", text: /Graduation year/
    assert_select "section#searching", text: /reverse the order/
    assert_select "section#editing", text: /Share my contact information/
  end

  private

  def assert_contents_links_resolve
    links = css_select(".guide-contents a")
    assert_not_empty links
    links.each { |link| assert_select "section#{link["href"]}" }
  end
end
