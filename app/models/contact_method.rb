class ContactMethod < ApplicationRecord
  CONTACT_TYPES = %w[email phone linkedin other].freeze

  belongs_to :alumnus

  validates :contact_type, inclusion: { in: CONTACT_TYPES }
  validates :contact_value, presence: true
  validates :contact_value, format: { with: URI::MailTo::EMAIL_REGEXP }, if: -> { contact_type == "email" }
  validates :is_primary, uniqueness: { scope: [ :alumnus_id, :contact_type ] }, if: :is_primary?
end
