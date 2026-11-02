class AccessRequest < ApplicationRecord
  class DecisionError < StandardError; end

  belongs_to :decided_by_user, class_name: "User", optional: true

  enum :status, { pending: "pending", approved: "approved", rejected: "rejected" }, default: :pending, validate: true
  normalizes :email, with: ->(email) { email.strip.downcase }
  normalizes :name, with: ->(name) { name.squish }

  validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :email, uniqueness: { conditions: -> { pending } }, if: :pending?
  validates :name, presence: { message: "is required" }
  # Sprint 3 (US-08, US-15): every approved person becomes a member, so the role
  # is no longer chosen on the request form.
  attribute :requested_role, :string, default: "member"
  validates :requested_role, inclusion: { in: %w[member] }
  validates :graduation_year, numericality: { only_integer: true, in: 1900..2100 }, allow_nil: true
  validate :name_has_both_parts

  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  def decide!(manager:, decision:)
    with_lock do
      raise DecisionError, "Not permitted" unless manager.reload.login_allowed? && manager.manager?
      raise DecisionError, "You cannot decide your own request." if email == manager.email
      raise DecisionError, "This request has already been decided." unless pending?
      raise DecisionError, "Choose approve or reject." unless %w[approved rejected].include?(decision)

      if decision == "approved"
        first_name, last_name = name.split(" ", 2)
        attributes = { google_uid: google_uid, first_name: first_name, last_name: last_name,
                       role: "member", active: true, public_test_account: false }
        user = User.find_by(email: email)
        if user
          user.with_lock do
            unless user.eligible_for_access_request?(uid: google_uid)
              raise DecisionError, "The request could not be approved. Check whether this account already exists."
            end
            user.update!(attributes)
          end
        else
          user = User.create!(attributes.merge(email: email))
        end
        unless user.alumnus
          Alumnus.create!(user: user, first_name: first_name, last_name: last_name,
                          graduation_year: graduation_year, created_by_user: manager, updated_by_user: manager)
        end
      end
      update!(status: decision, decided_by_user: manager, decided_at: Time.current)
    end
  end

  private

  def name_has_both_parts
    if name.present? && name.split.size < 2
      errors.add(:name, "must include a first and last name. Contact support if you use a single name.")
    end
  end
end
