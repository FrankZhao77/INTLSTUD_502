# AI-assisted code. Tool: oh-my-pi coding agent running gpt-6-astra, 2026-09-27 to 2026-09-28.
# Prompt (summarized): on the team's existing Alumnus model (first_name, last_name,
#   contact_methods, alumni_positions, audit fields), add validations, a
#   case-insensitive full/partial name search scope, the edit-permission rule
#   (manager, or the linked alumni-student owner only), nested contact and
#   position handling, and restorable removal/restore with active/removed
#   scopes, per the team's written specifications.
# Response: the scopes, validations, nested-attribute rules and permission
#   methods in this file.
# Reviewed, tested and edited by the INTLSTUD_502 team. Full specifications are
#   archived in the project notebook appendix; see README, "AI and LLM Disclaimer".

class Alumnus < ApplicationRecord
  class RemovalError < StandardError; end

  belongs_to :user, optional: true
  belongs_to :created_by_user, class_name: "User"
  belongs_to :updated_by_user, class_name: "User"
  belongs_to :deleted_by_user, class_name: "User", optional: true

  has_many :contact_methods, dependent: :destroy
  has_many :alumni_positions, dependent: :destroy

  accepts_nested_attributes_for :contact_methods, allow_destroy: true,
    reject_if: ->(attributes) { attributes["id"].blank? && attributes["contact_value"].blank? }
  accepts_nested_attributes_for :alumni_positions, allow_destroy: true,
    reject_if: ->(attributes) {
      attributes["id"].blank? &&
        %w[title start_year end_year].all? { |field| attributes[field].blank? }
    }

  before_validation :remove_cleared_contacts
  validate :unique_position_terms

  before_validation { self.last_name = "" if last_name.blank? }
  validates :first_name, presence: true
  validates :user_id, uniqueness: true, allow_nil: true
  validates :graduation_year, numericality: { only_integer: true, in: 1900..2100 }, allow_nil: true

  scope :active, -> { where(deleted_at: nil) }
  scope :removed, -> { where.not(deleted_at: nil) }
  scope :alphabetical, -> { order(:last_name, :first_name) }
  scope :search_by_name, ->(query) {
    active.where("(first_name || ' ' || last_name) ILIKE ?", "%#{sanitize_sql_like(query)}%")
  }

  # Sprint 3 (US-20): filters and name search combine; country and position match
  # any part of the entered text regardless of case. Blank values do not filter.
  scope :with_country, ->(country) { where("nationality ILIKE ?", "%#{sanitize_sql_like(country)}%") }
  scope :with_position, ->(title) {
    where(id: AlumniPosition.where("title ILIKE ?", "%#{sanitize_sql_like(title)}%").select(:alumnus_id))
  }
  scope :sorted_by, ->(column, direction) {
    descending = direction == "desc"
    ordered = ->(node) { (descending ? node.desc : node.asc).nulls_last }
    case column
    when "graduation_year" then order(ordered.call(arel_table[:graduation_year])).alphabetical
    when "country" then order(ordered.call(Arel.sql("NULLIF(lower(btrim(nationality)), '')"))).alphabetical
    else descending ? order(last_name: :desc, first_name: :desc) : alphabetical
    end
  }

  def self.directory(query: nil, year: nil, country: nil, position: nil, sort: nil, direction: nil)
    alumni = active.sorted_by(sort, direction)
    alumni = alumni.search_by_name(query) if query.present?
    alumni = alumni.where(graduation_year: year) if year.present?
    alumni = alumni.with_country(country) if country.present?
    alumni = alumni.with_position(position) if position.present?
    alumni
  end

  def full_name
    "#{first_name} #{last_name}".strip
  end

  def removed?
    deleted_at.present?
  end

  # Removing a record also removes the linked person's sign-in access (Sprint 3,
  # US-24), so a manager cannot remove their own record or the record of the last
  # manager who can still sign in. Uses the same lock as User#update_access so
  # concurrent role changes and removals cannot both strip the last manager.
  def remove!(by:)
    self.class.transaction do
      self.class.connection.execute("SELECT pg_advisory_xact_lock(431, 8)")
      reload
      raise ActiveRecord::RecordNotFound if removed?

      if user_id.present? && user_id == by&.id
        raise RemovalError, "You cannot remove your own record, because it would remove your access. Ask another manager."
      end
      if user&.manager? && user.login_allowed? &&
          !User.with_access.where(role: "manager").where.not(id: user_id).exists?
        raise RemovalError, "This record belongs to the last manager who can sign in. Assign another manager first."
      end

      update!(deleted_at: Time.current, deleted_by_user: by, updated_by_user: by)
    end
  end

  def restore!(by:)
    update!(deleted_at: nil, deleted_by_user: nil, updated_by_user: by)
  end

  def editable_by?(user)
    return false unless user

    user.manager? || (!removed? && user.member? && user_id.present? && user_id == user.id)
  end

  # Sprint 3 (US-22): managers and the record's owner always see its contact details.
  def contact_info_visible_to?(viewer)
    share_contact_info? || viewer.manager? || (user_id.present? && user_id == viewer.id)
  end

  private

  def remove_cleared_contacts
    contact_methods.each do |contact|
      contact.mark_for_destruction if contact.persisted? && contact.contact_value.blank?
    end
  end

  def unique_position_terms
    terms = {}
    alumni_positions.each do |position|
      next if position.marked_for_destruction? || position.title.blank? || position.start_year.blank?

      key = [ position.title.downcase, position.start_year ]
      if terms.key?(key)
        errors.add(:alumni_positions, "cannot repeat the same position and start year")
      else
        terms[key] = true
      end
    end
  end
end
