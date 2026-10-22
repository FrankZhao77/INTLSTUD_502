# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.

class User < ApplicationRecord
  has_secure_password validations: false

  enum :role, { manager: "manager", alumni_student: "alumni_student", isa_member: "isa_member" },
       default: :isa_member, validate: true

  attr_accessor :public_testing_role

  has_one :alumnus, dependent: :nullify
  has_many :created_alumni, class_name: "Alumnus", foreign_key: :created_by_user_id,
                            inverse_of: :created_by_user, dependent: :restrict_with_error
  has_many :updated_alumni, class_name: "Alumnus", foreign_key: :updated_by_user_id,
                            inverse_of: :updated_by_user, dependent: :restrict_with_error

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :first_name, :last_name, presence: true
  validates :email, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }

  def login_allowed?
    active? && (!public_test_account? || Rails.configuration.x.public_manager_testing)
  end

  def effective_role
    if !UatContext.active? && Rails.configuration.x.public_manager_testing && login_allowed?
      public_testing_role == "alumni_student" ? "alumni_student" : "manager"
    else
      role
    end
  end

  def manager?
    effective_role == "manager"
  end

  def alumni_student?
    effective_role == "alumni_student"
  end

  def isa_member?
    effective_role == "isa_member"
  end

  def update_access(attributes)
    self.class.transaction do
      # One transaction-scoped lock serializes all account-administration changes,
      # including changes to different managers. Row locks alone cannot do that.
      self.class.connection.execute("SELECT pg_advisory_xact_lock(431, 8)")
      reload
      was_active_manager = active? && role == "manager"
      assign_attributes(attributes)

      if was_active_manager && (!active? || role != "manager") &&
          !self.class.where(role: "manager", active: true).where.not(id: id).exists?
        errors.add(:base, "The last active manager cannot be demoted or deactivated.")
        false
      else
        save
      end
    end
  end

  def self.from_google(email:, uid:, avatar_url: nil, first_name: nil, last_name: nil)
    return nil if email.blank? || uid.blank?

    user = find_by(email: email.to_s.strip.downcase)
    if !user && !UatContext.active? && Rails.configuration.x.public_manager_testing
      return create!(email: email, google_uid: uid, avatar_url: avatar_url,
                     first_name: first_name.presence || "Test", last_name: last_name.presence || "User",
                     role: :manager, active: true, public_test_account: true)
    end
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
