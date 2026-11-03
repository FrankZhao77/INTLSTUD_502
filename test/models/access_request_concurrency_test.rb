require "test_helper"

class AccessRequestConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  test "US-15 0.9 competing requests cannot claim the same candidate" do
    manager = users(:manager)
    candidate = Alumnus.create!(first_name: "Race", last_name: "Candidate", created_by_user: manager, updated_by_user: manager)
    requests = 2.times.map do |index|
      AccessRequest.create!(email: "link-race-#{index}@example.com", google_uid: "link-race-#{index}",
                            name: "Race Candidate", graduation_year: 2026)
    end
    results = concurrently do |index|
      AccessRequest.find(requests[index].id).decide!(manager: User.find(manager.id), decision: "approved",
                                                   approval_choice: "link", linked_alumnus_id: candidate.id)
      :linked
    rescue AccessRequest::DecisionError
      :refused
    end
    assert_equal [ :linked, :refused ], results.sort
    assert_equal 1, requests.count { |request| request.reload.approved? }
    assert_equal 1, User.where(email: requests.map(&:email)).count
    assert_includes requests.map(&:user_id).compact, candidate.reload.user_id
  ensure
    AccessRequest.where(email: [ "link-race-0@example.com", "link-race-1@example.com" ]).delete_all
    candidate&.destroy!
    User.where(email: [ "link-race-0@example.com", "link-race-1@example.com" ]).delete_all
  end

  teardown do
    AccessRequest.where(email: "race-applicant@example.com").delete_all
    User.where(email: "race-applicant@example.com").delete_all
  end

  def concurrently
    ready = Queue.new
    start = Queue.new
    threads = 2.times.map do |index|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop
          yield index
        end
      end
    end
    2.times { ready.pop }
    2.times { start << true }
    threads.map(&:value)
  end

  test "competing pending inserts leave exactly one request" do
    results = concurrently do
      AccessRequest.create!(email: "race-applicant@example.com", name: "Taylor Example", requested_role: "member", graduation_year: 2026)
      :saved
    rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
      :duplicate
    end
    assert_equal [ :duplicate, :saved ], results.sort
    assert_equal 1, AccessRequest.pending.where(email: "race-applicant@example.com").count
  end

  test "competing approval and rejection produce one immutable decision with matching account state" do
    request = AccessRequest.create!(email: "race-applicant@example.com", google_uid: "race-google",
      name: "Taylor Example", requested_role: "member", graduation_year: 2026)
    manager_id = users(:manager).id
    results = concurrently do |index|
      AccessRequest.find(request.id).decide!(manager: User.find(manager_id), decision: index.zero? ? "approved" : "rejected")
      :decided
    rescue AccessRequest::DecisionError
      :already_decided
    end
    assert_equal [ :already_decided, :decided ], results.sort
    request.reload
    assert_equal manager_id, request.decided_by_user_id
    assert_not_nil request.decided_at
    assert_equal request.approved? ? 1 : 0, User.where(email: request.email).count
    assert_not request.pending?
  end
end
