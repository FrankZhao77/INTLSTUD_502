class AlumniPosition < ApplicationRecord
  belongs_to :alumnus

  normalizes :title, with: ->(title) { title.squish }

  validates :start_year, presence: true, numericality: { only_integer: true }
  validates :end_year, numericality: { only_integer: true, greater_than_or_equal_to: :start_year },
                       allow_nil: true, if: :start_year
  validates :title, presence: true, uniqueness: { scope: [ :alumnus_id, :start_year ], case_sensitive: false }

  def current?
    end_year.nil?
  end
end
