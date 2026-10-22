require "securerandom"

class UatWorkspace
  class Unavailable < StandardError; end

  LIFETIME = 8.hours
  SCHEMA_PATTERN = /\Auat_\d{10}_[0-9a-f]{24}\z/
  IDENTITIES = {
    "manager" => [ "Manager", "Morgan", "Manager" ],
    "alumni" => [ "Linked alumni student", "Alex", "Alumni" ],
    "member" => [ "Read-only ISA member", "Robin", "Member" ],
    "unlinked_alumni" => [ "Alumni student without profile", "Taylor", "Unlinked" ],
    "inactive" => [ "Deactivated account", "Casey", "Inactive" ],
    "applicant_one" => [ "New applicant one", "Jamie", "Applicant" ],
    "applicant_two" => [ "New applicant two", "Jordan", "Applicant" ],
    "pending_one" => [ "Older pending request", "Parker", "Pending" ],
    "pending_two" => [ "Newer pending request", "Pat", "Pending" ],
    "rejected" => [ "Rejected request", "Reese", "Rejected" ]
  }.to_h do |key, (label, first_name, last_name)|
    [ key, { label: label, first_name: first_name, last_name: last_name,
             email: "#{key}@uat.example.invalid", uid: "uat-synthetic-#{key}" }.freeze ]
  end.freeze

  class << self
    def enabled?
      Rails.configuration.x.public_manager_testing && ENV["APP_DEPLOYMENT"] == "staging"
    end

    def identities
      IDENTITIES
    end

    def valid_schema?(schema)
      schema.is_a?(String) && SCHEMA_PATTERN.match?(schema)
    end

    def exists?(schema)
      return false unless enabled? && valid_schema?(schema)

      ActiveRecord::Base.connection_pool.with_connection do |connection|
        connection.select_value("SELECT 1 FROM pg_catalog.pg_namespace WHERE nspname = #{connection.quote(schema)}").present?
      end
    end

    def within(schema)
      guard!(schema)
      raise Unavailable, "Workspace has expired or no longer exists" unless exists?(schema)

      ActiveRecord::Base.connection_pool.with_connection do |connection|
        original_path = connection.schema_search_path
        begin
          connection.clear_cache!
          connection.clear_query_cache
          # Never append public: schema.rb uses force: :cascade.
          connection.schema_search_path = connection.quote_column_name(schema)
          UatContext.set(schema: schema) { yield }
        ensure
          connection.schema_search_path = original_path
          connection.clear_cache!
          connection.clear_query_cache
        end
      end
    end

    def create!
      raise Unavailable, "Staging workspaces are disabled" unless enabled?

      schema = "uat_#{Time.current.to_i}_#{SecureRandom.hex(12)}"
      ActiveRecord::Base.connection_pool.with_connection do |connection|
        original_path = connection.schema_search_path
        begin
          connection.clear_cache!
          connection.clear_query_cache
          UatContext.set(schema: schema) do
            connection.transaction(requires_new: true) do
              connection.execute("CREATE SCHEMA #{connection.quote_column_name(schema)}")
              connection.schema_search_path = connection.quote_column_name(schema)
              load Rails.root.join("db/schema.rb")
              seed!
            end
          end
        ensure
          # Restoration occurs after PostgreSQL has rolled back a failed setup.
          connection.schema_search_path = original_path
          connection.clear_cache!
          connection.clear_query_cache
        end
      end
      schema
    end

    def destroy!(schema)
      guard!(schema)
      ActiveRecord::Base.connection_pool.with_connection do |connection|
        connection.execute("DROP SCHEMA IF EXISTS #{connection.quote_column_name(schema)} CASCADE")
        connection.clear_cache!
        connection.clear_query_cache
      end
    end

    private

    def guard!(schema)
      raise Unavailable, "Invalid or disabled staging workspace" unless enabled? && valid_schema?(schema)
    end

    def seed!
      users = { "manager" => :manager, "alumni" => :alumni_student, "member" => :isa_member,
                "unlinked_alumni" => :alumni_student, "inactive" => :isa_member }.to_h do |key, role|
        identity = identities.fetch(key)
        [ key, User.create!(identity.slice(:email, :first_name, :last_name).merge(
          google_uid: identity[:uid], role: role, active: key != "inactive")) ]
      end
      manager = users.fetch("manager")
      audit = { created_by_user: manager, updated_by_user: manager }
      own = Alumnus.create!(**audit, user: users.fetch("alumni"), first_name: "Alex", last_name: "Alumni",
                            graduation_year: 2024, nationality: "Synthetic")
      other = Alumnus.create!(**audit, first_name: "Sam", last_name: "Other", graduation_year: 2020)
      Alumnus.create!(**audit, first_name: "Blair", last_name: "Optional")
      removed = Alumnus.create!(**audit, first_name: "Drew", last_name: "Removed", graduation_year: 2019)
      removed.remove!(by: manager)
      own.contact_methods.create!(contact_type: "email", contact_value: identities.fetch("alumni")[:email], is_primary: true)
      own.contact_methods.create!(contact_type: "phone", contact_value: "+1 202 555 0100", is_primary: true)
      other.contact_methods.create!(contact_type: "other", contact_value: "Synthetic contact")
      president = IsaPosition.create!(title: "President", description: "Synthetic UAT position")
      volunteer = IsaPosition.create!(title: "Volunteer", description: "Synthetic UAT position")
      own.alumni_positions.create!(isa_position: president, start_year: 2022, end_year: 2023)
      own.alumni_positions.create!(isa_position: volunteer, start_year: 2024)
      other.alumni_positions.create!(isa_position: volunteer, start_year: 2018, end_year: 2020)
      %w[pending_one pending_two manager rejected alumni].each_with_index do |key, index|
        identity = identities.fetch(key)
        status = { "rejected" => "rejected", "alumni" => "approved" }.fetch(key, "pending")
        AccessRequest.create!(email: identity[:email], google_uid: identity[:uid],
          name: "#{identity[:first_name]} #{identity[:last_name]}", requested_role: index.odd? ? "isa_member" : "alumni_student",
          graduation_year: 2026, status: status, created_at: (5 - index).hours.ago,
          decided_by_user: status == "pending" ? nil : manager, decided_at: status == "pending" ? nil : 30.minutes.ago)
      end
    end
  end
end
