require "test_helper"

class UatWorkspacesTest < ActionDispatch::IntegrationTest
  setup do
    @previous_deployment = ENV["APP_DEPLOYMENT"]
    @previous_mode = Rails.configuration.x.public_manager_testing
    ENV["APP_DEPLOYMENT"] = "staging"
    Rails.configuration.x.public_manager_testing = true
    @original_search_path = connection.schema_search_path
    @existing_schemas = database_schemas
    sign_in_as(users(:manager))
    @owner_id = users(:manager).id
    @owner_email = users(:manager).email
    @public_before = public_records
  end

  teardown do
    begin
      connection.schema_search_path = @original_search_path
      UatContext.reset
      ENV["APP_DEPLOYMENT"] = "staging"
      Rails.configuration.x.public_manager_testing = true
      (database_schemas - @existing_schemas).each do |schema|
        UatWorkspace.destroy!(schema) if UatWorkspace.valid_schema?(schema)
      end
    ensure
      connection.schema_search_path = @original_search_path
      UatContext.reset
      ENV["APP_DEPLOYMENT"] = @previous_deployment
      Rails.configuration.x.public_manager_testing = @previous_mode
    end
  end

  test "creation isolates all foreign keys and leaves public application records unchanged" do
    schema = start_workspace
    assert_equal @public_before, public_records
    UatWorkspace.within(schema) do
      assert UatContext.active?
      assert_equal schema, UatContext.schema
      assert_equal schema, connection.select_value("SELECT current_schema()")
      assert_equal [ schema ], connection.select_values("SELECT unnest(current_schemas(false))")
      assert_equal "manager", sandbox_user(:manager).role
      assert_equal 1, User.where(role: "manager").count
      assert_not User.exists?(email: @owner_email)
    end
    foreign_keys = connection.select_rows(<<~SQL)
      SELECT source_namespace.nspname, target_namespace.nspname
      FROM pg_constraint constraint_row
      JOIN pg_class source_table ON source_table.oid = constraint_row.conrelid
      JOIN pg_namespace source_namespace ON source_namespace.oid = source_table.relnamespace
      JOIN pg_class target_table ON target_table.oid = constraint_row.confrelid
      JOIN pg_namespace target_namespace ON target_namespace.oid = target_table.relnamespace
      WHERE constraint_row.contype = 'f'
        AND source_namespace.nspname = #{connection.quote(schema)}
    SQL
    assert_not_empty foreign_keys
    assert foreign_keys.all? { |source, target| source == schema && target == schema }, foreign_keys.inspect
    assert_public_context
  end

  test "two browsers have independent records and reset replaces only its own workspace" do
    other = open_session
    other.sign_in_as(users(:manager))
    first_schema = start_workspace
    other_schema = start_workspace(other)
    assert_not_equal first_schema, other_schema
    post alumni_path, params: { alumnus: { first_name: "FirstBrowser", last_name: "Private" } }
    assert_redirected_to alumni_path
    other.post alumni_path, params: { alumnus: { first_name: "SecondBrowser", last_name: "Private" } }
    other.assert_redirected_to alumni_path
    UatWorkspace.within(first_schema) do
      assert Alumnus.exists?(first_name: "FirstBrowser")
      assert_not Alumnus.exists?(first_name: "SecondBrowser")
      sandbox_user(:member).update!(active: false)
    end
    UatWorkspace.within(other_schema) do
      assert Alumnus.exists?(first_name: "SecondBrowser")
      assert_not Alumnus.exists?(first_name: "FirstBrowser")
    end

    post reset_uat_workspace_path
    new_schema = session[:uat_schema]
    assert UatWorkspace.valid_schema?(new_schema)
    assert_not_equal first_schema, new_schema
    assert_not_includes database_schemas, first_schema
    assert_includes database_schemas, other_schema
    UatWorkspace.within(new_schema) do
      assert sandbox_user(:member).active?
      assert_not Alumnus.exists?(first_name: "FirstBrowser")
      assert_equal sandbox_user(:manager).id, session[:user_id]
      assert AccessRequest.find_by!(email: identity(:pending_one)[:email]).pending?
    end
    other.get users_path
    other.assert_response :success
    UatWorkspace.within(other_schema) { assert Alumnus.exists?(first_name: "SecondBrowser") }
    assert_equal @public_before, public_records
    assert_public_context
  end

  test "removing workspace cookie cannot reinterpret a sandbox id as a public user" do
    schema = start_workspace
    create_public_id_collision(schema)
    assert_not_nil cookies["uat_workspace"]
    cookies.delete("uat_workspace")
    assert_nil cookies["uat_workspace"]
    get users_path
    assert_redirected_to login_path
    assert_nil session[:user_id]
    assert_nil session[:uat_schema]
    assert_public_context
  end

  test "tampered workspace cookie cannot reinterpret a sandbox id as a public user" do
    schema = start_workspace
    create_public_id_collision(schema)
    cookies[:uat_workspace] = "tampered-not-an-encrypted-workspace"
    get users_path
    assert_redirected_to login_path
    assert_nil session[:user_id]
    assert_nil session[:uat_schema]
    assert_public_context
  end

  test "turning staging opt in off closes controls and clears sandbox authentication" do
    start_workspace
    Rails.configuration.x.public_manager_testing = false
    assert_workspace_disabled
  end

  test "nonstaging deployment independently closes controls even when flag stays enabled" do
    start_workspace
    ENV["APP_DEPLOYMENT"] = "production"
    assert_workspace_disabled
  end

  test "real Google callback cannot import an identity or replace sandbox authentication" do
    schema = start_workspace
    simulate(:member)
    member_id = session[:user_id]
    original_users = UatWorkspace.within(schema) { User.order(:id).map(&:attributes) }
    mock_google_auth(users(:manager))
    get "/auth/google_oauth2/callback"
    assert_redirected_to uat_workspace_path
    assert_equal member_id, session[:user_id]
    assert_equal schema, session[:uat_schema]
    assert_nil session[:access_request_identity]
    UatWorkspace.within(schema) do
      assert_equal original_users, User.order(:id).map(&:attributes)
      assert_not User.exists?(email: @owner_email)
    end
    get users_path
    assert_response :forbidden
    assert_equal @public_before, public_records
    assert_public_context
  end

  test "unknown simulated applicant follows submission approval and stored requested role" do
    schema = start_workspace
    simulate(:applicant_one)
    assert_redirected_to new_access_request_path
    assert_nil session[:user_id]
    assert_equal schema, session[:uat_schema]
    UatWorkspace.within(schema) { assert_not User.exists?(email: identity(:applicant_one)[:email]) }
    post access_requests_path, params: { access_request: {
      name: "Applicant One", requested_role: "alumni_student", graduation_year: 2026,
      email: "forged@example.invalid", google_uid: "forged"
    } }
    assert_redirected_to access_request_status_path
    request_id = UatWorkspace.within(schema) do
      request = AccessRequest.find_by!(email: identity(:applicant_one)[:email])
      assert request.pending?
      assert_equal identity(:applicant_one)[:uid], request.google_uid
      request.id
    end
    get alumni_path
    assert_redirected_to login_path
    get uat_workspace_path
    assert_response :success
    simulate(:manager)
    patch approve_access_request_path(request_id)
    assert_redirected_to access_requests_path
    simulate(:applicant_one)
    assert_redirected_to alumni_path
    UatWorkspace.within(schema) do
      user = sandbox_user(:applicant_one)
      assert_equal "alumni_student", user.role
      assert_equal user.id, session[:user_id]
      assert_not_nil user.alumnus
      assert AccessRequest.find(request_id).approved?
    end
    get users_path
    assert_response :forbidden
    assert_equal @public_before, public_records
  end

  test "rejected and inactive simulated identities never gain directory access" do
    schema = start_workspace
    simulate(:rejected)
    assert_redirected_to access_request_status_path
    assert_nil session[:user_id]
    get alumni_path
    assert_redirected_to login_path
    simulate(:inactive)
    assert_redirected_to login_path
    assert_nil session[:user_id]
    get alumni_path
    assert_redirected_to login_path
    UatWorkspace.within(schema) do
      assert_not sandbox_user(:inactive).active?
      assert AccessRequest.find_by!(email: identity(:rejected)[:email]).rejected?
    end
    assert_equal @public_before, public_records
  end

  test "ISA remains read only and role preview cannot grant sandbox manager access" do
    schema = start_workspace
    simulate(:member)
    get alumni_path
    assert_response :success
    get users_path
    assert_response :forbidden
    patch public_testing_role_path, params: { role: "manager" }
    assert_response :not_found
    get users_path
    assert_response :forbidden
    before = UatWorkspace.within(schema) { Alumnus.count }
    post alumni_path, params: { alumnus: { first_name: "Forbidden", last_name: "Member" } }
    assert_response :forbidden
    UatWorkspace.within(schema) do
      assert_equal before, Alumnus.count
      assert_equal "isa_member", sandbox_user(:member).role
    end
  end

  test "alumni can update their own profile but cannot mutate another profile" do
    schema = start_workspace
    own_id, other_id = UatWorkspace.within(schema) do
      own = sandbox_user(:alumni).alumnus
      [ own.id, Alumnus.where.not(id: own.id).first!.id ]
    end
    simulate(:alumni)
    patch alumnus_path(own_id), params: { alumnus: { nationality: "Own profile change" } }
    assert_redirected_to alumnus_path(own_id)
    original = UatWorkspace.within(schema) { Alumnus.find(other_id).attributes }
    patch alumnus_path(other_id), params: { alumnus: { nationality: "Unauthorized" } }
    assert_response :forbidden
    delete alumnus_path(other_id)
    assert_response :forbidden
    UatWorkspace.within(schema) do
      assert_equal "Own profile change", Alumnus.find(own_id).nationality
      assert_equal original, Alumnus.find(other_id).attributes
    end
    assert_equal @public_before, public_records
  end

  test "last stored manager guard ignores public managers and prevents self approval" do
    User.create!(email: "extra-public-manager@example.invalid", first_name: "Public", last_name: "Manager", role: "manager", active: true)
    public_before = public_records
    schema = start_workspace
    manager_id, request_id = UatWorkspace.within(schema) do
      [ sandbox_user(:manager).id, AccessRequest.find_by!(email: identity(:manager)[:email], status: "pending").id ]
    end
    patch user_path(manager_id), params: { user: { role: "isa_member" } }
    assert_response :unprocessable_entity
    patch deactivate_user_path(manager_id)
    assert_response :unprocessable_entity
    patch approve_access_request_path(request_id)
    assert_redirected_to access_requests_path
    UatWorkspace.within(schema) do
      assert_equal "manager", sandbox_user(:manager).role
      assert sandbox_user(:manager).active?
      assert AccessRequest.find(request_id).pending?
    end
    assert_equal public_before, public_records
  end

  test "simulated sign in rejects arbitrary identity and cannot operate outside a workspace" do
    post sign_in_uat_workspace_path, params: { identity: "manager" }
    assert_response :not_found
    schema = start_workspace
    manager_id = session[:user_id]
    post sign_in_uat_workspace_path, params: {
      identity: "arbitrary@example.invalid", email: users(:manager).email,
      uid: "forged", user_id: @owner_id, schema: "public"
    }
    assert_response :bad_request
    assert_equal manager_id, session[:user_id]
    assert_equal schema, session[:uat_schema]
    assert_equal @public_before, public_records
  end

  test "signout preserves workspace controls and exit restores only the real owner" do
    schema = start_workspace
    delete logout_path
    assert_nil session[:user_id]
    get uat_workspace_path
    assert_response :success
    assert_equal schema, session[:uat_schema]
    simulate(:manager)
    get users_path
    assert_response :success
    delete uat_workspace_path
    assert_nil session[:uat_schema]
    assert_equal @owner_id, session[:user_id]
    assert_not_includes database_schemas, schema
    get users_path
    assert_response :success
    assert_equal @public_before, public_records
    assert_public_context
  end

  test "workspace scope restores connection and context when an operation raises" do
    schema = start_workspace
    error = assert_raises(RuntimeError) do
      UatWorkspace.within(schema) do
        assert UatContext.active?
        raise "workspace operation failed"
      end
    end
    assert_equal "workspace operation failed", error.message
    assert_public_context
    assert_equal @public_before, public_records
  end

  test "a different valid workspace cookie cannot reuse the previous namespace session" do
    first_schema = start_workspace
    other = open_session
    other.sign_in_as(users(:manager))
    other_schema = start_workspace(other)
    assert_not_equal first_schema, other_schema
    cookies[:uat_workspace] = other.cookies[:uat_workspace]
    get users_path
    assert_redirected_to login_path
    assert_nil session[:user_id]
    assert_public_context
    assert_equal @public_before, public_records
  end

  test "expired workspace cannot authenticate or restore a sandbox user in public" do
    start_workspace
    travel 9.hours do
      get users_path
      assert_redirected_to login_path
      assert_nil session[:user_id]
      assert_nil session[:uat_schema]
    end
    assert_public_context
    assert_equal @public_before, public_records
  end

  test "removed schema fails closed without falling back to public tables" do
    schema = start_workspace
    create_public_id_collision(schema)
    UatWorkspace.destroy!(schema)
    get users_path
    assert_redirected_to login_path
    assert_nil session[:user_id]
    assert_nil session[:uat_schema]
    assert_public_context
  end

  test "a deactivated real owner revokes sandbox access and cannot be restored by exit" do
    start_workspace
    User.find(@owner_id).update!(active: false)
    public_before = public_records
    get users_path
    assert_redirected_to login_path
    assert_nil session[:user_id]
    delete uat_workspace_path
    assert_nil session[:user_id]
    assert_equal public_before, public_records
    assert_public_context
  end

  test "request scope restores connection and context when rendering raises" do
    start_workspace
    original_identities = UatWorkspace.method(:identities)
    UatWorkspace.define_singleton_method(:identities) { raise "workspace rendering failed" }
    error = assert_raises(StandardError) do
      get uat_workspace_path, env: { "action_dispatch.show_exceptions" => :none }
    end
    assert_includes error.message, "workspace rendering failed"
    assert_public_context
    assert_equal @public_before, public_records
  ensure
    UatWorkspace.define_singleton_method(:identities, original_identities) if original_identities
  end

  private

  def connection
    ActiveRecord::Base.connection
  end

  def database_schemas
    connection.select_values("SELECT nspname FROM pg_namespace ORDER BY nspname")
  end

  def public_records
    connection.select_values("SELECT tablename FROM pg_tables WHERE schemaname = 'public' ORDER BY tablename").to_h do |table|
      quoted_table = connection.quote_table_name("public.#{table}")
      [ table, connection.select_values("SELECT row_to_json(record)::text FROM #{quoted_table} record ORDER BY row_to_json(record)::text") ]
    end
  end

  def start_workspace(browser = self)
    browser.post uat_workspace_path
    schema = browser.session[:uat_schema]
    assert UatWorkspace.valid_schema?(schema), "creation must establish a validated workspace namespace"
    assert_includes database_schemas, schema
    assert_public_context
    schema
  end

  def identity(key)
    UatWorkspace.identities.fetch(key.to_s)
  end

  def sandbox_user(key)
    User.find_by!(email: identity(key)[:email])
  end

  def simulate(key)
    post sign_in_uat_workspace_path, params: { identity: key.to_s }
  end

  def create_public_id_collision(schema)
    sandbox_id = UatWorkspace.within(schema) { sandbox_user(:manager).id }
    assert_equal sandbox_id, session[:user_id]
    collision = User.find_by(id: sandbox_id)
    if collision
      collision.update!(active: true, role: "manager")
    else
      User.create!(id: sandbox_id, email: "collision@example.invalid", first_name: "Public", last_name: "Collision", active: true, role: "manager")
    end
    assert User.find(sandbox_id).login_allowed?
  end

  def assert_workspace_disabled
    get uat_workspace_path
    assert_response :not_found
    assert_nil session[:user_id]
    assert_nil session[:uat_schema]
    post uat_workspace_path
    assert_response :not_found
    post reset_uat_workspace_path
    assert_response :not_found
    post sign_in_uat_workspace_path, params: { identity: "manager" }
    assert_response :not_found
    delete uat_workspace_path
    assert_response :not_found
    get alumni_path
    assert_redirected_to login_path
    assert_equal @public_before, public_records
    assert_public_context
  end

  def assert_public_context
    assert_equal @original_search_path, connection.schema_search_path
    assert_not UatContext.active?
    assert_nil UatContext.schema
  end
end
