class AlumniPosition < ApplicationRecord
  belongs_to :alumnus
  belongs_to :isa_position

  validates :start_year, presence: true, numericality: { only_integer: true }
  validates :end_year, numericality: { only_integer: true, greater_than_or_equal_to: :start_year },
                       allow_nil: true, if: :start_year
  validates :isa_position_id, uniqueness: { scope: [ :alumnus_id, :start_year ] }

  def current?
    end_year.nil?
  end
end
