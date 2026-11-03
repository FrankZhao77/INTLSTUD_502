require "test_helper"

class AlumniNationalityTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:manager))
    @record = alumni(:amir)
  end

  test "US-19 0.2 0.3 directory list shows the country untranslated or Not provided when blank" do
    @record.update!(nationality: "Côte d’Ivoire")
    alumni(:name_only).update!(nationality: nil)
    get alumni_path
    assert_select ".directory-table thead th", text: "Country"
    assert_select ".directory-table tbody tr", text: /#{@record.full_name}/ do
      assert_select 'td[translate="no"]', text: "Côte d’Ivoire"
    end
    assert_select ".directory-table tbody tr", text: /#{alumni(:name_only).full_name}/ do
      assert_select "td:not([translate])", text: "Not provided"
    end
  end

  test "US-26 0.1 0.2 profession is optional, saves from the form and shows untranslated" do
    get edit_alumnus_path(@record)
    assert_select 'label[for="alumnus_profession"]', text: "Current profession / employer"
    assert_select 'input[name="alumnus[profession]"][type="text"][translate="no"]:not([required])'

    get alumnus_path(@record)
    assert_select "dt", text: "Current profession / employer" do |labels|
      assert_equal "Not provided", labels.first.next_element.text.strip
    end

    patch alumnus_path(@record), params: { alumnus: { profession: "Engineer, Acme Corp" } }
    assert_redirected_to alumnus_path(@record)
    follow_redirect!
    assert_select 'dd span[translate="no"]', text: "Engineer, Acme Corp"

    get alumni_path
    assert_select ".directory-table tbody tr", text: /#{@record.full_name}/ do
      assert_select 'td[translate="no"]', text: "Engineer, Acme Corp"
    end
  end

  test "US-26 a member can set profession only on their own linked record" do
    sign_in_as(users(:member))
    patch alumnus_path(@record), params: { alumnus: { profession: "Teacher" } }
    assert_equal "Teacher", @record.reload.profession
    get alumni_path
    assert_select ".directory-table tbody tr", text: /#{@record.full_name}/ do
      assert_select 'td[translate="no"]', text: "Teacher"
    end

    patch alumnus_path(@record), params: { alumnus: { profession: "" } }
    get alumni_path
    assert_select ".directory-table tbody tr", text: /#{@record.full_name}/ do
      assert_select "td:last-child:not([translate])", text: "Not provided"
    end

    other = alumni(:name_only)
    patch alumnus_path(other), params: { alumnus: { profession: "Teacher" } }
    assert_response :forbidden
    assert_nil other.reload.profession
  end

  test "manager creates a nationality and its displayed value is excluded from translation" do
    get new_alumnus_path
    assert_response :success
    assert_select 'label[for="alumnus_nationality"]', text: "Country"
    assert_select 'input[name="alumnus[nationality]"][type="text"][translate="no"]:not([required])'

    assert_difference "Alumnus.count", 1 do
      post alumni_path, params: { alumnus: {
        first_name: "Sample", last_name: "Graduate", nationality: "Côte d’Ivoire"
      } }
    end
    assert_redirected_to alumni_path
    record = Alumnus.order(:id).last
    assert_equal "Côte d’Ivoire", record.nationality
    get alumnus_path(record)
    assert_response :success
    assert_select "dt", text: "Country"
    assert_select 'dd span[translate="no"]', text: "Côte d’Ivoire"
  end

  test "manager and linked alumnus can update nationality through the existing edit form" do
    [ users(:manager), users(:member) ].each_with_index do |user, index|
      sign_in_as(user)
      previous = index.zero? ? "Canada" : "México"
      @record.update!(nationality: previous)
      get edit_alumnus_path(@record)
      assert_response :success
      assert_select 'input[name="alumnus[nationality]"][translate="no"][value=?]', previous

      value = index.zero? ? "México" : "日本"
      patch alumnus_path(@record), params: { alumnus: { nationality: value } }
      assert_redirected_to alumnus_path(@record)
      assert_equal value, @record.reload.nationality
      assert_equal user, @record.updated_by_user
      follow_redirect!
      assert_select 'dd span[translate="no"]', text: value
    end
  end

  test "blank nationality remains optional on create and displays the missing value" do
    [ nil, "", "   " ].each do |value|
      assert_difference "Alumnus.count", 1 do
        post alumni_path, params: { alumnus: {
          first_name: "Sample", last_name: "Graduate", nationality: value
        } }
      end
      assert_redirected_to alumni_path
      record = Alumnus.order(:id).last
      assert record.nationality.blank?
      get alumnus_path(record)
      assert_select "dt", text: "Country" do |labels|
        assert_equal "Not provided", labels.first.next_element.text.strip
        assert_nil labels.first.next_element["translate"]
        assert_empty labels.first.next_element.css('[translate="no"]')
      end
    end
  end

  test "linked alumnus can clear a previously saved nationality" do
    @record.update!(nationality: "Canada")
    sign_in_as(users(:member))
    patch alumnus_path(@record), params: { alumnus: { nationality: "" } }
    assert_redirected_to alumnus_path(@record)
    assert_equal "", @record.reload.nationality
    follow_redirect!
    assert_select "dt", text: "Country" do |labels|
      assert_equal "Not provided", labels.first.next_element.text.strip
    end
  end

  test "failed validation retains entered nationality without saving it" do
    @record.update!(nationality: "Canada")
    patch alumnus_path(@record), params: { alumnus: { first_name: "", nationality: "México" } }
    assert_response :unprocessable_entity
    assert_equal "Canada", @record.reload.nationality
    assert_select 'input[name="alumnus[nationality]"][translate="no"][value="México"]'
  end

  test "members cannot create records and can change nationality only on their own linked record" do
    sign_in_as(users(:unlinked_member))
    assert_no_difference "Alumnus.count" do
      post alumni_path, params: { alumnus: {
        first_name: "Sample", last_name: "Graduate", nationality: "Canada"
      } }
    end
    assert_response :forbidden
    @record.update!(nationality: "Canada")
    assert_nationality_edit_denied(@record)
    # Sprint 3 US-08: any member linked to a record may edit it.
    @record.update!(user: users(:unlinked_member))
    patch alumnus_path(@record), params: { alumnus: { nationality: "México" } }
    assert_redirected_to alumnus_path(@record)
    assert_equal "México", @record.reload.nationality
  end

  test "alumni cannot set another alumnus nationality" do
    sign_in_as(users(:member))
    other = alumni(:name_only)
    other.update!(nationality: "Canada")
    assert_nationality_edit_denied(other)
  end

  private

  def assert_nationality_edit_denied(record)
    original = record.attributes
    get edit_alumnus_path(record)
    assert_response :forbidden
    patch alumnus_path(record), params: { alumnus: { nationality: "México" } }
    assert_response :forbidden
    assert_select "h1", text: "Not permitted"
    assert_equal original, record.reload.attributes
  end
end
