require "test_helper"

class ProfileLinkingConcurrencyTest < ActionDispatch::IntegrationTest
  self.use_transactional_tests = false

  setup do
    @member = users(:unlinked_member)
    @manager = users(:manager)
    @records = 2.times.map do |index|
      Alumnus.create!(first_name: "Concurrent", last_name: "Profile #{index}",
        created_by_user: @manager, updated_by_user: @manager)
    end
  end

  teardown do
    Alumnus.where(user_id: @member.id).where.not(id: @records.map(&:id)).destroy_all
    @records.each { |record| record.reload.destroy! }
  end

  test "simultaneous self submissions save exactly one profile" do
    sessions = [ signed_in_session(@member), signed_in_session(@member) ]
    assert_difference -> { Alumnus.uncached { Alumnus.count } }, 1 do
      race(sessions.map do |session|
        -> { session.post my_profile_path, params: { alumnus: { first_name: "Concurrent", last_name: "Owner" } } }
      end)
    end
    assert_equal 1, Alumnus.where(user_id: @member.id).count
    sessions.each { |session| assert_equal 303, session.response.status }
  end

  test "two managers cannot link different records to the same member" do
    sessions = [ signed_in_session(@manager), signed_in_session(@manager) ]
    assert_no_difference "Alumnus.count" do
      race(sessions.zip(@records).map do |session, record|
        -> { session.patch link_member_alumnus_path(record), params: { user_id: @member.id } }
      end)
    end
    assert_equal 1, Alumnus.where(user_id: @member.id).count
    assert_equal 1, @records.count { |record| record.reload.user_id.nil? }
  end

  test "two managers cannot assign the same record to different members" do
    other = User.create!(first_name: "Other", last_name: "Member",
      email: "profile-race@example.com", role: "member", active: true)
    sessions = [ signed_in_session(@manager), signed_in_session(@manager) ]
    race(sessions.zip([ @member, other ]).map do |session, member|
      -> { session.patch link_member_alumnus_path(@records.first), params: { user_id: member.id } }
    end)
    assert_includes [ @member.id, other.id ], @records.first.reload.user_id
    assert_equal 1, Alumnus.where(user_id: [ @member.id, other.id ]).count
  ensure
    @records.first.update!(user: nil)
    other&.destroy!
  end

  test "manager linking and self creation share the one profile invariant" do
    member_session = signed_in_session(@member)
    manager_session = signed_in_session(@manager)
    race([
      -> { member_session.post my_profile_path, params: { alumnus: { first_name: "Concurrent", last_name: "Owner" } } },
      -> { manager_session.patch link_member_alumnus_path(@records.first), params: { user_id: @member.id } }
    ])
    assert_equal 1, Alumnus.where(user_id: @member.id).count
    assert_equal 303, member_session.response.status
    assert_equal 303, manager_session.response.status
  end

  private

  def signed_in_session(user)
    mock_google_auth(user)
    open_session.tap do |session|
      session.get "/auth/google_oauth2/callback"
      assert_equal 302, session.response.status
    end
  end

  def race(actions)
    ready = Queue.new
    start = Queue.new
    threads = actions.map do |action|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop
          action.call
        end
      end
    end
    actions.size.times { ready.pop }
    actions.size.times { start << true }
    threads.each(&:value)
  ensure
    threads&.each { |thread| thread.kill if thread.alive? }
  end
end
