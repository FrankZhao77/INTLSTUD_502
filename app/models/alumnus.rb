class Alumnus < ApplicationRecord
  belongs_to :user, optional: true
  belongs_to :created_by_user, class_name: "User"
  belongs_to :updated_by_user, class_name: "User"

  has_many :contact_methods, dependent: :destroy
  has_many :alumni_positions, dependent: :destroy
  has_many :isa_positions, through: :alumni_positions

  validates :first_name, :last_name, presence: true
  validates :user_id, uniqueness: true, allow_nil: true
  validates :graduation_year, numericality: { only_integer: true, in: 1900..2100 }, allow_nil: true

  scope :alphabetical, -> { order(:last_name, :first_name) }
  scope :search_by_name, ->(query) {
    where("(first_name || ' ' || last_name) ILIKE ?", "%#{sanitize_sql_like(query)}%")
  }

  def full_name
    "#{first_name} #{last_name}"
  end
end
