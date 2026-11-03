# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.
require "test_helper"
require "csv"

class AlumniExportTest < ActionDispatch::IntegrationTest
  test "US-21 0.1 managers see Export on the directory and it keeps the current filters" do
    sign_in_as(users(:manager))
    get alumni_path
    assert_select "a[href=?]", export_alumni_path, text: "Export"

    get alumni_path(country: "canada", sort: "country")
    assert_select "a[href=?]", export_alumni_path(country: "canada", sort: "country"), text: "Export"
  end

  test "US-21 0.2 export is an Excel-readable file with one row per alumnus and every column" do
    sign_in_as(users(:manager))
    record = alumni(:amir)
    record.update!(nationality: "Côte d’Ivoire", profession: "Engineer", graduation_year: 2024)

    get export_alumni_path
    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_match(/attachment; filename="alumni-directory-\d{4}-\d{2}-\d{2}\.csv"/, response.headers["Content-Disposition"])
    assert response.body.dup.force_encoding("UTF-8").start_with?("﻿"), "Excel needs a byte-order mark for UTF-8"

    rows = parsed_rows
    assert_equal [ "Name", "Email", "Phone", "Graduation year", "Country", "Current profession / employer", "Positions held" ], rows.headers
    assert_equal Alumnus.active.count, rows.size
    row = rows.find { |candidate| candidate["Name"] == record.full_name }
    assert_equal record.contact_methods.where(contact_type: "email").pluck(:contact_value).join("; "), row["Email"]
    assert_equal record.contact_methods.where(contact_type: "phone").pluck(:contact_value).join("; "), row["Phone"]
    assert_equal "2024", row["Graduation year"]
    assert_equal "Côte d’Ivoire", row["Country"]
    assert_equal "Engineer", row["Current profession / employer"]
    assert_equal "President (2022 – 2024); Treasurer (2021 – 2022)", row["Positions held"]
  end

  test "US-16 0.2 0.3 0.4 0.7 export renders optional years in stable nil-last order" do
    sign_in_as(users(:manager))
    record = alumni(:name_only)
    record.alumni_positions.create!(title: 'Events, "culture" coordinator')
    record.alumni_positions.create!(title: "Secretary", end_year: 2030)
    record.alumni_positions.create!(title: "President", start_year: 2025)
    record.alumni_positions.create!(title: "Treasurer", start_year: 2025, end_year: 2026)

    get export_alumni_path
    assert_response :success
    row = parsed_rows.find { |candidate| candidate["Name"] == record.full_name }
    assert_equal 'President (2025 – to present); Treasurer (2025 – 2026); Events, "culture" coordinator; Secretary (2030)',
      row["Positions held"]
  end

  test "US-21 0.3 removed records are not exported" do
    sign_in_as(users(:manager))
    removed = alumni(:name_only)
    removed.update!(deleted_at: Time.current, deleted_by_user: users(:manager), updated_by_user: users(:manager))

    get export_alumni_path
    assert_not_includes parsed_rows.map { |row| row["Name"] }, removed.full_name
    assert_equal Alumnus.active.count, parsed_rows.size
  end

  test "US-21 0.4 only the alumni shown by the current filters are exported" do
    sign_in_as(users(:manager))
    alumni(:amir).update!(nationality: "Canada")

    get export_alumni_path(country: "CAN")
    assert_equal [ alumni(:amir).full_name ], parsed_rows.map { |row| row["Name"] }

    get export_alumni_path(q: "no such person")
    assert_empty parsed_rows
  end

  test "US-21 0.5 members receive Not permitted and do not see Export" do
    sign_in_as(users(:member))
    get alumni_path
    assert_select "a", text: "Export", count: 0

    get export_alumni_path
    assert_response :forbidden
    assert_select "h1", text: "Not permitted"
    assert_select "select#language-select"
    assert_not_includes response.body, alumni(:amir).contact_methods.first.contact_value
  end

  test "US-21 signed-out export requests go to sign-in" do
    get export_alumni_path
    assert_redirected_to login_path
  end

  test "US-21 typed text cannot run as a spreadsheet formula and phone numbers are kept" do
    sign_in_as(users(:manager))
    record = alumni(:amir)
    record.update!(first_name: "=HYPERLINK(\"http://evil\")", profession: "@SUM(1)", nationality: " -1+1")
    record.contact_methods.where(contact_type: "phone").update_all(contact_value: "+1 979-555-0100")

    get export_alumni_path
    row = parsed_rows.find { |candidate| candidate["Name"].include?("HYPERLINK") }
    assert row["Name"].start_with?("'=")
    assert_equal "'@SUM(1)", row["Current profession / employer"]
    assert_equal "' -1+1", row["Country"]
    assert_equal "+1 979-555-0100", row["Phone"]
  end

  private

  def parsed_rows
    CSV.parse(response.body.dup.force_encoding("UTF-8").delete_prefix("﻿"), headers: true)
  end
end
