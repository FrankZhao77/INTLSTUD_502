# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

class User < ApplicationRecord
  has_secure_password validations: false

  enum :role, { manager: "manager", alumni_student: "alumni_student", isa_member: "isa_member" },
       default: :isa_member, validate: true

  has_one :alumnus, dependent: :nullify
  has_many :created_alumni, class_name: "Alumnus", foreign_key: :created_by_user_id,
                            inverse_of: :created_by_user, dependent: :restrict_with_error
  has_many :updated_alumni, class_name: "Alumnus", foreign_key: :updated_by_user_id,
                            inverse_of: :updated_by_user, dependent: :restrict_with_error

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :first_name, :last_name, presence: true
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }

  def login_allowed?
    active? && !public_test_account?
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
      was_active_manager = login_allowed? && manager?
      assign_attributes(attributes)

      if was_active_manager && (!active? || role != "manager") &&
          !self.class.where(role: "manager", active: true, public_test_account: false).where.not(id: id).exists?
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
