class AlumniPosition < ApplicationRecord
  belongs_to :alumnus

  normalizes :title, with: ->(title) { title.squish }

  # Preserve untouched legacy history and transfers of already-stored requests.
  validates :start_year, presence: { message: "is required" },
                         if: -> { validation_context != :stored_submission && (new_record? || changed?) }
  validates :start_year, :end_year, numericality: { only_integer: true }, allow_nil: true
  validates :end_year, numericality: { greater_than_or_equal_to: :start_year },
                       if: -> { start_year.present? && end_year.present? }
  validates :title, presence: true

  def current?
    start_year.present? && end_year.nil?
  end

  def history_sort_key
    [ start_year.nil? ? 1 : 0, -(start_year || 0), id || 0 ]
  end

  def years_held
    return end_year.to_s if start_year.nil?

    "#{start_year} – #{end_year || "to present"}"
  end
end
