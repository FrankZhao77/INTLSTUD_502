require "test_helper"

class MyProfilesTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:member)
    @previous_profile = alumni(:amir)
    @previous_profile.update!(user: nil)
  end

  test "Google single name prefill never borrows stored surname and creates one profile" do
    stored_name = @user.attributes.slice("first_name", "last_name")
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(@user,
      info: { email: @user.email, name: "Taylor" })
    get "/auth/google_oauth2/callback"
    get my_profile_path
    assert_response :success
    assert_select "input[name='alumnus[first_name]'][value=Taylor]"
    assert_select "input[name='alumnus[last_name]']" do |inputs|
      assert_equal "", inputs.first["value"].to_s
      assert_nil inputs.first["required"]
    end
    assert_difference "Alumnus.count", 1 do
      post my_profile_path, params: { alumnus: { first_name: "Taylor" } }
    end
    profile = @user.reload.alumnus
    assert_equal "", profile.last_name
    assert_equal "Taylor", profile.full_name
    assert_equal stored_name, @user.attributes.slice("first_name", "last_name")
    assert_redirected_to alumnus_path(profile)
    follow_redirect!
    assert_select "dt", text: "Last name" do |labels|
      assert_equal "Not provided", labels.first.next_element.text
    end
    get my_profile_path
    assert_redirected_to alumnus_path(profile)
  end

  test "pre registered single name member can save a new profile" do
    @user.update!(first_name: "Taylor", last_name: nil)
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(@user,
      info: { email: @user.email, name: nil })
    get "/auth/google_oauth2/callback"
    get my_profile_path
    assert_response :success
    assert_select "input[name='alumnus[first_name]'][value=Taylor]"
    assert_difference "Alumnus.count", 1 do
      post my_profile_path, params: { alumnus: { first_name: "Taylor", last_name: "" } }
    end
    assert_equal "", @user.reload.alumnus.last_name
    assert_equal "Taylor", @user.full_name
  end

  test "full profile saves nested fields and invalid submission retains every entered value" do
    sign_in_as(@user)
    attributes = {
      first_name: "", last_name: "Retained", graduation_year: 2025,
      nationality: "Canada", profession: "Engineer", share_contact_info: "1",
      contact_methods_attributes: { "0" => { contact_type: "email", contact_value: "retained@example.com" } },
      alumni_positions_attributes: { "0" => { title: "Treasurer", start_year: 2020, end_year: 2021 } }
    }
    assert_no_difference [ "Alumnus.count", "ContactMethod.count", "AlumniPosition.count" ] do
      post my_profile_path, params: { alumnus: attributes }
      assert_response :unprocessable_entity
    end
    assert_nil @user.reload.alumnus
    assert_select "input[name='alumnus[last_name]'][value=Retained]"
    assert_select "input[name='alumnus[nationality]'][value=Canada]"
    assert_select "input[name='alumnus[profession]'][value=Engineer]"
    assert_select "input[name='alumnus[graduation_year]'][value='2025']"
    assert_select "input[type=email][value='retained@example.com']"
    assert_select "input[value=Treasurer]"
    assert_select "input[type=checkbox][name='alumnus[share_contact_info]'][checked]"

    attributes[:first_name] = "Saved"
    assert_difference [ "Alumnus.count", "ContactMethod.count", "AlumniPosition.count" ], 1 do
      post my_profile_path, params: { alumnus: attributes }
    end
    profile = @user.reload.alumnus
    assert_redirected_to alumnus_path(profile)
    assert_equal [ "Saved", "Retained", 2025, "Canada", "Engineer", true ],
      [ profile.first_name, profile.last_name, profile.graduation_year, profile.nationality, profile.profession, profile.share_contact_info ]
    assert_equal "retained@example.com", profile.contact_methods.sole.contact_value
    assert_equal [ "Treasurer", 2020, 2021 ], profile.alumni_positions.sole.attributes.values_at("title", "start_year", "end_year")
  end

  test "own profile creation requires a start for used positions but ignores empty rows" do
    sign_in_as(@user)
    [ "", "2024" ].each do |end_year|
      assert_no_difference [ "Alumnus.count", "AlumniPosition.count" ] do
        post my_profile_path, params: { alumnus: {
          first_name: "Taylor",
          alumni_positions_attributes: [ { title: "Volunteer", start_year: "", end_year: end_year } ]
        } }
      end
      assert_response :unprocessable_entity
      assert_select '[role="alert"]', text: /Start year is required/i
      assert_nil @user.reload.alumnus
    end
    assert_difference "Alumnus.count", 1 do
      assert_no_difference "AlumniPosition.count" do
        post my_profile_path, params: { alumnus: {
          first_name: "Taylor",
          alumni_positions_attributes: [ { title: "", start_year: "", end_year: "" } ]
        } }
      end
    end
    assert_redirected_to alumnus_path(@user.reload.alumnus)
  end

  test "manager explicitly links an approved member once without changing profile details" do
    sign_in_as(users(:manager))
    get alumnus_path(@previous_profile)
    assert_select "form[action=?]", link_member_alumnus_path(@previous_profile)
    assert_select "select[name=user_id]:not([translate=no])" do
      assert_select "option[value='']:not([translate=no])", text: "Select a member"
      assert_select "option[value=?][translate=no]", @user.id.to_s
      assert_select "option:not([value='']):not([translate=no])", count: 0
    end
    original = @previous_profile.attributes.except("user_id", "updated_by_user_id", "updated_at")
    assert_no_difference [ "Alumnus.count", "User.count" ] do
      patch link_member_alumnus_path(@previous_profile), params: { user_id: @user.id }
    end
    assert_redirected_to alumnus_path(@previous_profile)
    assert_equal @user.id, @previous_profile.reload.user_id
    assert_equal users(:manager).id, @previous_profile.updated_by_user_id
    assert_equal original, @previous_profile.attributes.except("user_id", "updated_by_user_id", "updated_at")
    patch link_member_alumnus_path(@previous_profile), params: { user_id: users(:unlinked_member).id }
    assert_equal @user.id, @previous_profile.reload.user_id
    get alumnus_path(@previous_profile)
    assert_select "form[action=?]", link_member_alumnus_path(@previous_profile), count: 0
    sign_in_as(@user)
    get my_profile_path
    assert_redirected_to alumnus_path(@previous_profile)
    get edit_alumnus_path(@previous_profile)
    assert_response :success
  end

  test "members cannot link accounts and manager linking rejects ineligible targets" do
    sign_in_as(@user)
    get alumnus_path(@previous_profile)
    assert_select "form[action=?]", link_member_alumnus_path(@previous_profile), count: 0
    patch link_member_alumnus_path(@previous_profile), params: { user_id: @user.id }
    assert_response :forbidden
    assert_nil @previous_profile.reload.user_id

    sign_in_as(users(:manager))
    target = users(:unlinked_member)
    [ { active: false }, { active: true, public_test_account: true },
      { public_test_account: false, role: "manager" } ].each do |attributes|
      target.update!(attributes)
      patch link_member_alumnus_path(@previous_profile), params: { user_id: target.id }
      assert_nil @previous_profile.reload.user_id
    end
    target.update!(role: "member")
    other = Alumnus.create!(first_name: "Other", last_name: "Profile", user: target,
      created_by_user: users(:manager), updated_by_user: users(:manager))
    patch link_member_alumnus_path(@previous_profile), params: { user_id: target.id }
    assert_nil @previous_profile.reload.user_id
    other.update!(user: nil)
    @previous_profile.remove!(by: users(:manager))
    patch link_member_alumnus_path(@previous_profile), params: { user_id: target.id }
    assert_nil @previous_profile.reload.user_id
  end

  test "a member linked after opening creation cannot create a duplicate" do
    sign_in_as(@user)
    get my_profile_path
    @previous_profile.update!(user: @user)
    assert_no_difference "Alumnus.count" do
      post my_profile_path, params: { alumnus: { first_name: "Duplicate", last_name: "Profile" } }
    end
    assert_redirected_to alumnus_path(@previous_profile)
  end

  test "unlinked alumni can navigate to explicit creation without GET creating a record" do
    original_name = @user.attributes.slice("first_name", "last_name")
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(@user,
      info: { email: @user.email, name: "Current Google Name" })
    get "/auth/google_oauth2/callback"

    assert_no_difference "Alumnus.count" do
      get alumni_path
      assert_select "nav a[href=?]", my_profile_path
      get my_profile_path
      assert_response :success
      assert_select "form[action=?][method=post]", my_profile_path
      assert_select "input[name='alumnus[first_name]'][value=Current]"
      assert_select "input[name='alumnus[last_name]'][value='Google Name']"
      assert_select "input[type=email][value=?]", @user.email
      assert_select "input[name='alumnus[profession]'][translate=no]"
      assert_select "form[data-action='keydown->alumni-form#preventImplicitSubmit']"
      assert_nil @user.reload.alumnus
    end
    assert_equal original_name, @user.reload.attributes.slice("first_name", "last_name")

    post my_profile_path, params: { alumnus: { first_name: "Corrected", last_name: "Saved Name" } }
    profile = @user.reload.alumnus
    assert_redirected_to alumnus_path(profile)
    assert_equal [ "Corrected", "Saved Name" ], [ profile.first_name, profile.last_name ]
    sign_in_as(@user)
    get my_profile_path
    assert_redirected_to alumnus_path(profile)
    assert_equal [ "Corrected", "Saved Name" ], [ profile.reload.first_name, profile.last_name ]
    assert_equal original_name, @user.reload.attributes.slice("first_name", "last_name")
  end

  test "sign out clears Google prefill and missing Google name uses the next member stored name" do
    sign_in_as(@user)
    assert_equal "Google Display Name", session[:google_name]
    delete logout_path
    assert_nil session[:google_name]

    other = users(:unlinked_member)
    OmniAuth.config.mock_auth[:google_oauth2] = google_auth_for(other,
      info: { email: other.email })
    get "/auth/google_oauth2/callback"
    assert_nil session[:google_name]
    get my_profile_path
    assert_response :success
    assert_select "input[name='alumnus[first_name]'][value=?]", other.first_name
    assert_select "input[name='alumnus[last_name]'][value=?]", other.last_name
    assert_nil other.reload.alumnus
  end

  test "creation ignores submitted identity and never claims matching directory records" do
    @previous_profile.update!(first_name: @user.first_name, last_name: @user.last_name)
    contact_methods(:amir_email).update!(contact_value: @user.email)
    original = @previous_profile.attributes
    sign_in_as(@user)

    assert_difference "Alumnus.count", 1 do
      assert_no_difference [ "ContactMethod.count", "AlumniPosition.count", "User.count" ] do
        post my_profile_path, params: {
          user_id: users(:manager).id,
          first_name: "Impersonated",
          alumnus: {
            id: @previous_profile.id, user_id: users(:unlinked_member).id,
            first_name: "Forged", last_name: "Identity", graduation_year: 2026,
            created_by_user_id: users(:manager).id, updated_by_user_id: users(:manager).id
          }
        }
      end
    end

    profile = @user.reload.alumnus
    assert_response :see_other
    assert_redirected_to alumnus_path(profile)
    assert_equal [ "Forged", "Identity" ], [ profile.first_name, profile.last_name ]
    assert_equal @user.id, profile.user_id
    assert_equal @user.id, profile.created_by_user_id
    assert_equal @user.id, profile.updated_by_user_id
    assert_equal 2026, profile.graduation_year
    assert_equal original, @previous_profile.reload.attributes
  end

  test "created profile is editable by its owner but other records remain protected" do
    sign_in_as(@user)
    post my_profile_path, params: { alumnus: { first_name: "My", last_name: "Profile" } }
    profile = @user.reload.alumnus
    follow_redirect!
    assert_response :success
    get edit_alumnus_path(profile)
    assert_select "form[action=?]", alumnus_path(profile)

    patch alumnus_path(profile), params: { alumnus: {
      first_name: "Updated", graduation_year: 2025, user_id: users(:unlinked_member).id
    } }
    assert_redirected_to alumnus_path(profile)
    assert_equal "Updated", profile.reload.first_name
    assert_equal 2025, profile.graduation_year
    assert_equal @user.id, profile.user_id

    original = @previous_profile.attributes
    get edit_alumnus_path(@previous_profile)
    assert_response :forbidden
    patch alumnus_path(@previous_profile), params: { alumnus: { first_name: "Stolen" } }
    assert_response :forbidden
    assert_equal original, @previous_profile.reload.attributes
  end

  test "repeated POST reuses the same profile without changing saved details" do
    sign_in_as(@user)
    post my_profile_path, params: { alumnus: { first_name: "My", last_name: "Profile" } }
    profile = @user.reload.alumnus
    profile.update!(first_name: "Already edited", graduation_year: 2024)
    original = profile.attributes

    assert_no_difference "Alumnus.count" do
      2.times do
        post my_profile_path
        assert_response :see_other
        assert_redirected_to alumnus_path(profile)
      end
    end
    assert_equal original, profile.reload.attributes
    assert_equal 1, Alumnus.where(user: @user).count
  end

  test "an existing linked active profile is reused without changing its audit fields" do
    @previous_profile.update!(user: @user)
    original = @previous_profile.attributes
    sign_in_as(@user)

    get my_profile_path
    assert_redirected_to alumnus_path(@previous_profile)
    assert_no_difference "Alumnus.count" do
      post my_profile_path
      assert_response :see_other
      assert_redirected_to alumnus_path(@previous_profile)
    end
    assert_equal original, @previous_profile.reload.attributes
  end

  test "removed profile blocks recreation until a manager restores it" do
    @previous_profile.update!(user: @user)
    @previous_profile.remove!(by: users(:manager))
    original = @previous_profile.attributes
    # Sprint 3 US-24: with the record removed the member cannot sign in at all.
    sign_in_as(@user)
    assert_redirected_to login_path

    get my_profile_path
    assert_redirected_to login_path
    assert_no_difference "Alumnus.count" do
      post my_profile_path
      assert_redirected_to login_path
    end
    assert_equal original, @previous_profile.reload.attributes

    @previous_profile.restore!(by: users(:manager))
    sign_in_as(@user)
    assert_redirected_to alumni_path
    assert_no_difference "Alumnus.count" do
      post my_profile_path
      assert_redirected_to alumnus_path(@previous_profile)
    end
    follow_redirect!
    assert_response :success
  end

  test "managers cannot use self creation even with a linked record" do
    [ users(:manager) ].each do |user|
      [ false, true ].each do |linked|
        @previous_profile.update!(user: linked ? user : nil)
        original = @previous_profile.attributes
        sign_in_as(user)
        get alumni_path
        assert_select "nav a[href=?]", my_profile_path, count: 0
        get my_profile_path
        assert_response :forbidden
        assert_no_difference "Alumnus.count" do
          post my_profile_path, params: { user_id: @user.id }
          assert_response :forbidden
        end
        assert_equal original, @previous_profile.reload.attributes
      end
    end
  end

  test "an alumni session cannot create after its role or active status changes" do
    sign_in_as(@user)
    @user.update!(role: :manager)
    assert_no_difference "Alumnus.count" do
      post my_profile_path
      assert_response :forbidden
    end

    @user.update!(role: :member)
    sign_in_as(@user)
    @user.update!(active: false)
    assert_no_difference "Alumnus.count" do
      post my_profile_path
      assert_redirected_to login_path
    end
  end

  test "Sprint 3 US-08 a member without a linked profile can create one" do
    member = users(:unlinked_member)
    sign_in_as(member)
    get alumni_path
    assert_select "nav a[href=?]", my_profile_path
    assert_difference "Alumnus.count", 1 do
      post my_profile_path, params: { alumnus: { first_name: member.first_name, last_name: member.last_name } }
    end
    profile = member.reload.alumnus
    assert_redirected_to alumnus_path(profile)
    assert_equal member, profile.created_by_user
  end

  test "anonymous requests must sign in and cannot create records" do
    get my_profile_path
    assert_redirected_to login_path
    assert_no_difference "Alumnus.count" do
      post my_profile_path
      assert_redirected_to login_path
    end
  end
end
