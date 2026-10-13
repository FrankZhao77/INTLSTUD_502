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
  belongs_to :user, optional: true
  belongs_to :created_by_user, class_name: "User"
  belongs_to :updated_by_user, class_name: "User"
  belongs_to :deleted_by_user, class_name: "User", optional: true

  has_many :contact_methods, dependent: :destroy
  has_many :alumni_positions, dependent: :destroy
  has_many :isa_positions, through: :alumni_positions

  accepts_nested_attributes_for :contact_methods, allow_destroy: true,
    reject_if: ->(attributes) { attributes["id"].blank? && attributes["contact_value"].blank? }
  accepts_nested_attributes_for :alumni_positions, allow_destroy: true,
    reject_if: ->(attributes) {
      attributes["id"].blank? &&
        %w[isa_position_id start_year end_year].all? { |field| attributes[field].blank? }
    }

  before_validation :remove_cleared_contacts
  validate :unique_position_terms

  validates :first_name, :last_name, presence: true
  validates :user_id, uniqueness: true, allow_nil: true
  validates :graduation_year, numericality: { only_integer: true, in: 1900..2100 }, allow_nil: true

  scope :active, -> { where(deleted_at: nil) }
  scope :removed, -> { where.not(deleted_at: nil) }
  scope :alphabetical, -> { order(:last_name, :first_name) }
  scope :search_by_name, ->(query) {
    active.where("(first_name || ' ' || last_name) ILIKE ?", "%#{sanitize_sql_like(query)}%")
  }

  def full_name
    "#{first_name} #{last_name}"
  end

  def removed?
    deleted_at.present?
  end

  def remove!(by:)
    update!(deleted_at: Time.current, deleted_by_user: by, updated_by_user: by)
  end

  def restore!(by:)
    update!(deleted_at: nil, deleted_by_user: nil, updated_by_user: by)
  end

  def editable_by?(user)
    return false unless user

    user.manager? || (!removed? && user.alumni_student? && user_id.present? && user_id == user.id)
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
      next if position.marked_for_destruction? || position.isa_position_id.blank? || position.start_year.blank?

      key = [ position.isa_position_id, position.start_year ]
      if terms.key?(key)
        errors.add(:alumni_positions, "cannot repeat the same position and start year")
      else
        terms[key] = true
      end
    end
  end
end
