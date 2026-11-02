class AccessRequest < ApplicationRecord
  class DecisionError < StandardError; end

  belongs_to :decided_by_user, class_name: "User", optional: true
  belongs_to :user, optional: true
  belongs_to :linked_alumnus, class_name: "Alumnus", optional: true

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
  validates :graduation_year, presence: true, numericality: { only_integer: true, in: 1900..2100 }
  validate :valid_positions
  validate :name_has_both_parts

  scope :newest_first, -> { order(created_at: :desc, id: :desc) }
  def matching_alumni
    contact_matches = ContactMethod.where(contact_type: "email")
      .where("lower(btrim(contact_value)) = ?", email).select(:alumnus_id)
    Alumnus.active.where(user_id: nil).where(
      "lower(regexp_replace(btrim(first_name || ' ' || last_name), '\\s+', ' ', 'g')) = :name OR id IN (:contacts)",
      name: name.to_s.squish.downcase, contacts: contact_matches
    ).alphabetical
  end

  def positions_attributes=(rows)
    rows = rows.values if rows.respond_to?(:values)
    self.positions = Array(rows).map { |row| row.to_h.stringify_keys.slice("title", "start_year", "end_year") }
      .reject { |row| row.values.all?(&:blank?) }
  end

  def decide!(manager:, decision:, approval_choice: nil, linked_alumnus_id: nil)
    with_lock do
      raise DecisionError, "Not permitted" unless manager.reload.login_allowed? && manager.manager?
      raise DecisionError, "You cannot decide your own request." if email == manager.email
      raise DecisionError, "This request has already been decided." unless pending?
      raise DecisionError, "Choose approve or reject." unless %w[approved rejected].include?(decision)

      if decision == "approved"
        candidate = approval_candidate!(approval_choice, linked_alumnus_id)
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
        profile = user.alumnus
        raise DecisionError, "This account already has a profile; it cannot link another record." if profile && candidate
        profile ||= candidate || Alumnus.new(first_name: first_name, last_name: last_name, created_by_user: manager)
        merge_submission!(profile, user, manager) unless profile.removed?
        self.user = user
        self.linked_alumnus = candidate
        self.approval_choice = candidate ? "link" : "keep_separate"
      end
      update!(status: decision, decided_by_user: manager, decided_at: Time.current)
    end
  end

  private
  def approval_candidate!(choice, candidate_id)
    matches = matching_alumni
    if choice == "link"
      candidate = Alumnus.lock.find_by(id: candidate_id)
      unless candidate && matching_alumni.where(id: candidate.id).exists?
        raise DecisionError, "The selected record is no longer an active, unlinked match. Review the request again."
      end
      candidate
    elsif choice.present? && choice != "keep_separate"
      raise DecisionError, "Choose Link or Keep separate."
    elsif matches.exists? && choice != "keep_separate"
      raise DecisionError, "Choose Link or Keep separate before approving a matching request."
    end
  end

  def merge_submission!(profile, approved_user, manager)
    profile.user = approved_user
    profile.updated_by_user = manager
    profile.share_contact_info = share_contact_info if profile.new_record?
    { graduation_year: graduation_year, nationality: country, profession: profession }.each do |field, value|
      profile.public_send("#{field}=", value) if profile.public_send(field).blank?
    end
    { "email" => email, "phone" => phone }.each do |type, value|
      next if value.blank? || profile.contact_methods.any? { |contact| contact.contact_type == type && contact.contact_value.present? }

      contact = profile.contact_methods.find { |entry| entry.contact_type == type } || profile.contact_methods.build(contact_type: type)
      contact.contact_value = value
    end
    positions.each do |attributes|
      position = AlumniPosition.new(attributes)
      saved = profile.alumni_positions.find { |entry| entry.title.to_s.strip.casecmp?(position.title.to_s.strip) && entry.start_year == position.start_year }
      if saved
        saved.end_year = position.end_year if saved.end_year.blank? && position.end_year.present?
      else
        profile.alumni_positions << position
      end
    end
    profile.save!
  end

  def valid_positions
    unless positions.is_a?(Array) && positions.all? { |row| row.is_a?(Hash) && (row.keys - %w[title start_year end_year]).empty? }
      errors.add(:positions, "must contain position titles and optional years")
      return
    end
    terms = {}
    positions.each do |attributes|
      position = AlumniPosition.new(attributes.merge("alumnus" => Alumnus.new))
      unless position.valid?
        position.errors.full_messages.each { |message| errors.add(:positions, message) }
      end
      key = [ position.title.to_s.strip.downcase, position.start_year ]
      errors.add(:positions, "cannot repeat the same position and start year") if terms[key]
      terms[key] = true
    end
  end


  def name_has_both_parts
    if name.present? && name.split.size < 2
      errors.add(:name, "must include a first and last name. Contact support if you use a single name.")
    end
  end
end
