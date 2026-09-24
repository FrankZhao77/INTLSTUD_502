class IsaPosition < ApplicationRecord
  has_many :alumni_positions, dependent: :restrict_with_error
  has_many :alumni, through: :alumni_positions

  validates :title, presence: true, uniqueness: { case_sensitive: false }
end
