require "test_helper"

class UserAccessConcurrencyTest < ActiveSupport::TestCase
  # Threads need independent committed connections to exercise the database lock.
  self.use_transactional_tests = false

  test "competing changes cannot remove both remaining active managers" do
    first = users(:manager)
    second = users(:isa_member)
    originals = [ first, second ].to_h { |user| [ user.id, user.attributes.slice("role", "active") ] }
    threads = nil

    [ [ { role: "alumni_student" }, { role: "isa_member" } ],
      [ { active: false }, { active: false } ],
      [ { role: "alumni_student" }, { active: false } ] ].each do |changes|
      first.update!(role: "manager", active: true)
      second.update!(role: "manager", active: true)
      ready = Queue.new
      start = Queue.new
      threads = [ first.id, second.id ].zip(changes).map do |id, attributes|
        Thread.new do
          ActiveRecord::Base.connection_pool.with_connection do
            user = User.find(id)
            ready << true
            start.pop
            user.update_access(attributes)
          end
        end
      end
      2.times { ready.pop }
      2.times { start << true }
      results = threads.map(&:value)
      assert_equal [ false, true ], results.sort_by { |value| value ? 1 : 0 }
      assert_equal 1, User.where(role: "manager", active: true).count
    end
  ensure
    threads&.each { |thread| thread.kill if thread.alive? }
    originals&.each { |id, attributes| User.find(id).update!(attributes) }
  end
end
