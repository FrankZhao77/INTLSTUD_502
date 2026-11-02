# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.
require "test_helper"

class AlumniDirectoryFilterTest < ActionDispatch::IntegrationTest
  setup do
    # An unlinked member: removing a linked member's record would end their access (US-24).
    sign_in_as(User.create!(email: "filter-viewer@example.com", first_name: "Filter", last_name: "Viewer", role: "member"))
    Alumnus.update_all(deleted_at: Time.current, deleted_by_user_id: users(:manager).id)
    @ana = add("Ana", "Alvarez", 2020, "Mexico", [ "President" ])
    @bo = add("Bo", "Brown", 2022, "Canada", [ "Vice President" ])
    @cy = add("Cy", "Chen", 2022, "New Mexico", [ "Treasurer" ])
    @di = add("Di", "Diaz", nil, nil, [])
  end

  test "US-20 0.1 name, graduation year and country headings sort and a second click reverses" do
    get alumni_path
    assert_equal [ @ana, @bo, @cy, @di ], listed
    assert_select 'th[aria-sort="ascending"] a', text: /Name/

    get alumni_path(sort: "name", direction: "desc")
    assert_equal [ @di, @cy, @bo, @ana ], listed

    get alumni_path(sort: "graduation_year", direction: "asc")
    assert_equal [ @ana, @bo, @cy, @di ], listed
    assert_select "th a[href=?]", alumni_path(sort: "graduation_year", direction: "desc")

    get alumni_path(sort: "graduation_year", direction: "desc")
    assert_equal [ @bo, @cy, @ana, @di ], listed

    get alumni_path(sort: "country", direction: "asc")
    assert_equal [ @bo, @ana, @cy, @di ], listed

    get alumni_path(sort: "country", direction: "desc")
    assert_equal [ @cy, @ana, @bo, @di ], listed
  end

  test "US-20 0.1 unknown sort values fall back to the default order" do
    get alumni_path(sort: "password_digest; DROP TABLE users", direction: "sideways")
    assert_response :success
    assert_equal [ @ana, @bo, @cy, @di ], listed
  end

  test "US-20 0.2 graduation year shows only that class and offers only saved years" do
    get alumni_path(year: 2022)
    assert_equal [ @bo, @cy ], listed
    assert_select 'select[name="year"] option[selected]', text: "2022"
    assert_select 'select[name="year"] option', text: "2020"
    assert_select 'select[name="year"] option', text: "1999", count: 0
  end

  test "US-20 0.3 country matches any part regardless of case" do
    get alumni_path(country: "mexico")
    assert_equal [ @ana, @cy ], listed
    assert_select 'input[name="country"][value="mexico"][translate="no"]'
  end

  test "US-20 0.4 position matches any part regardless of case" do
    get alumni_path(position: "PRESIDENT")
    assert_equal [ @ana, @bo ], listed
    get alumni_path(position: "treas")
    assert_equal [ @cy ], listed
  end

  test "US-20 filters treat percent and underscore as literal characters" do
    get alumni_path(country: "%")
    assert_empty listed
    get alumni_path(position: "_")
    assert_empty listed
  end

  test "US-20 0.5 filters and name search combine and keep the sort" do
    get alumni_path(q: "b", year: 2022, country: "can", position: "vice")
    assert_equal [ @bo ], listed

    get alumni_path(year: 2022, sort: "name", direction: "desc")
    assert_equal [ @cy, @bo ], listed
    assert_select 'input[type="hidden"][name="sort"][value="name"]'
    assert_select 'input[type="hidden"][name="direction"][value="desc"]'
    assert_select "th a[href=?]", alumni_path(year: 2022, sort: "country", direction: "asc")

    get alumni_path(q: "ana", year: 2022)
    assert_empty listed
  end

  test "US-20 0.6 Clear returns the full directory" do
    get alumni_path(year: 2022, country: "can")
    assert_select "a[href=?]", alumni_path, text: "Clear"
    get alumni_path
    assert_equal 4, listed.size
  end

  test "US-20 0.7 no matches shows No alumni found instead of an empty table" do
    [ { year: 1999 }, { country: "Atlantis" }, { position: "Astronaut" } ].each do |filters|
      get alumni_path(filters)
      assert_select "p.empty-state", text: "No alumni found"
      assert_select ".directory-table", count: 0
    end
  end

  test "US-20 removed records stay out of filter results" do
    @bo.update!(deleted_at: Time.current, deleted_by_user: users(:manager), updated_by_user: users(:manager))
    get alumni_path(year: 2022)
    assert_equal [ @cy ], listed
  end

  private

  def add(first_name, last_name, year, country, titles)
    record = Alumnus.create!(first_name: first_name, last_name: last_name, graduation_year: year, nationality: country,
                             created_by_user: users(:manager), updated_by_user: users(:manager))
    titles.each { |title| record.alumni_positions.create!(title: title, start_year: 2019) }
    record
  end

  def listed
    names = css_select(".directory-table tbody th").map { |cell| cell.text.strip }
    names.map { |name| Alumnus.active.find { |record| record.full_name == name } }
  end
end
