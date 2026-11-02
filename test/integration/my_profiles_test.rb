require "test_helper"

class MyProfilesTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:member)
    @previous_profile = alumni(:amir)
    @previous_profile.update!(user: nil)
  end

  test "unlinked alumni can navigate to explicit creation without GET creating a record" do
    sign_in_as(@user)

    assert_no_difference "Alumnus.count" do
      get alumni_path
      assert_select "nav a[href=?]", my_profile_path, text: "My profile"
      get my_profile_path
      assert_response :success
      assert_select "form[action=?][method=post]", my_profile_path
      assert_nil @user.reload.alumnus
    end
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
    assert_redirected_to edit_alumnus_path(profile)
    assert_equal [ @user.first_name, @user.last_name ], [ profile.first_name, profile.last_name ]
    assert_equal @user.id, profile.user_id
    assert_equal @user.id, profile.created_by_user_id
    assert_equal @user.id, profile.updated_by_user_id
    assert_nil profile.graduation_year
    assert_equal original, @previous_profile.reload.attributes
  end

  test "created profile is editable by its owner but other records remain protected" do
    sign_in_as(@user)
    post my_profile_path
    profile = @user.reload.alumnus
    follow_redirect!
    assert_response :success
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
    post my_profile_path
    profile = @user.reload.alumnus
    profile.update!(first_name: "Already edited", graduation_year: 2024)
    original = profile.attributes

    assert_no_difference "Alumnus.count" do
      2.times do
        post my_profile_path
        assert_response :see_other
        assert_redirected_to edit_alumnus_path(profile)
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
      assert_redirected_to edit_alumnus_path(@previous_profile)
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
      assert_redirected_to edit_alumnus_path(@previous_profile)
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
    assert_select "nav a[href=?]", my_profile_path, text: "My profile"
    assert_difference "Alumnus.count", 1 do
      post my_profile_path
    end
    profile = member.reload.alumnus
    assert_redirected_to edit_alumnus_path(profile)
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
