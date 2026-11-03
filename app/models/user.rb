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

  before_validation { self.last_name = "" if last_name.blank? }
  validates :first_name, presence: true
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }

  # Accounts that can currently sign in normally: approved, active, and not
  # linked to a removed alumni record (Sprint 3, US-24).
  scope :with_access, -> {
    where(active: true, public_test_account: false)
      .where.not(id: Alumnus.removed.where.not(user_id: nil).select(:user_id))
  }

  def full_name
    "#{first_name} #{last_name}".strip
  end

  def login_allowed?
    active? && !record_removed? && !public_test_account?
  end

  # Removing a person's alumni record removes their access; restoring the record
  # restores it (Sprint 3, US-24). Read fresh so a removal applies on the next request.
  def record_removed?
    persisted? && Alumnus.removed.exists?(user_id: id)
  end

  # public_test_account marks accounts left over from earlier open staging testing.
  # They were never approved, so they must request access like anyone else.
  def eligible_for_access_request?(uid:)
    public_test_account? && active? && !record_removed? && (google_uid.blank? || google_uid == uid)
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

  def self.from_google(email:, uid:, avatar_url: nil)
    return nil if email.blank? || uid.blank?

    user = find_by(email: email.to_s.strip.downcase)
    return nil unless user

    user.with_lock(requires_new: true) do
      return nil unless user.login_allowed?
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
