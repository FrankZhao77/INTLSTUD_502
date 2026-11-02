# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

class User < ApplicationRecord
  has_secure_password validations: false

  # Sprint 3 (US-08, US-14, US-15): two kinds of users. Every approved person is a
  # member; managers approve requests, change roles and maintain all records.
  enum :role, { manager: "manager", member: "member" }, default: :member, validate: true

  has_one :alumnus, dependent: :nullify
  has_many :created_alumni, class_name: "Alumnus", foreign_key: :created_by_user_id,
                            inverse_of: :created_by_user, dependent: :restrict_with_error
  has_many :updated_alumni, class_name: "Alumnus", foreign_key: :updated_by_user_id,
                            inverse_of: :updated_by_user, dependent: :restrict_with_error

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :first_name, :last_name, presence: true
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }

  attr_accessor :public_testing_role

  def effective_role
    if Rails.configuration.x.public_manager_testing && self.class.roles.key?(public_testing_role)
      public_testing_role
    else
      role
    end
  end

  def manager?
    effective_role == "manager"
  end

  def member?
    effective_role == "member"
  end

  # Accounts that can currently sign in normally: approved, active, and not
  # linked to a removed alumni record (Sprint 3, US-24).
  scope :with_access, -> {
    where(active: true, public_test_account: false)
      .where.not(id: Alumnus.removed.where.not(user_id: nil).select(:user_id))
  }

  def login_allowed?
    active? && !record_removed? && (!public_test_account? || Rails.configuration.x.public_manager_testing)
  end

  # Removing a person's alumni record removes their access; restoring the record
  # restores it (Sprint 3, US-24). Read fresh so a removal applies on the next request.
  def record_removed?
    persisted? && Alumnus.removed.exists?(user_id: id)
  end

  def eligible_for_access_request?(uid:)
    public_test_account? && active? && (google_uid.blank? || google_uid == uid)
  end

  def update_access(attributes)
    self.class.transaction do
      # One transaction-scoped lock serializes all account-administration changes,
      # including changes to different managers. Row locks alone cannot do that.
      self.class.connection.execute("SELECT pg_advisory_xact_lock(431, 8)")
      reload
      was_active_manager = active? && !public_test_account? && role == "manager"
      assign_attributes(attributes)

      if was_active_manager && (!active? || role != "manager") &&
          !self.class.with_access.where(role: "manager").where.not(id: id).exists?
        errors.add(:base, "The last active manager cannot be demoted or deactivated.")
        false
      else
        save
      end
    end
  end

  def self.from_google(email:, uid:, avatar_url: nil, name: nil, allow_public_entry: true)
    return nil if email.blank? || uid.blank?

    email = email.to_s.strip.downcase
    public_entry = allow_public_entry && Rails.configuration.x.public_manager_testing
    user = find_by(email: email)
    if public_entry && (user.nil? || user.public_test_account?)
      access_request = AccessRequest.where(email: email).newest_first.first
      return nil if access_request&.google_uid.present? && access_request.google_uid != uid
    end
    unless user
      return nil unless public_entry
      return nil if exists?(google_uid: uid)

      first_name, last_name = name.to_s.strip.split(/\s+/, 2)
      return create!(
        email: email, google_uid: uid, avatar_url: avatar_url,
        first_name: first_name.presence || "Public", last_name: last_name.presence || "Tester",
        role: :member, active: true, public_test_account: true
      )
    end

    user.with_lock(requires_new: true) do
      return nil unless user.active? && !user.record_removed? && (!user.public_test_account? || public_entry)
      return nil if user.google_uid.present? && user.google_uid != uid

      user.google_uid = uid
      user.avatar_url = avatar_url
      user.save! if user.changed?
    end
    user
  rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid, ActiveRecord::RecordNotFound
    nil
  end
end
