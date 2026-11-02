# AI-assisted code — see README "AI and LLM Disclaimer" and the header in app/controllers/alumni_controller.rb.
# Sprint 3 (US-21, SCRUM-82): the spreadsheet a manager downloads from the directory.
require "csv"

class DirectoryExport
  HEADERS = [ "Name", "Email", "Phone", "Graduation year", "Country", "Current profession / employer", "Positions held" ].freeze
  # Excel reads the byte-order mark as UTF-8, which keeps accented names intact.
  BYTE_ORDER_MARK = "﻿".freeze
  FORMULA_START = /\A\s*[=+\-@]/
  PHONE_NUMBER = /\A\s*[+\-]?[\d\s().-]+\z/

  def initialize(alumni)
    @alumni = alumni
  end

  def to_csv
    BYTE_ORDER_MARK + CSV.generate do |csv|
      csv << HEADERS
      @alumni.includes(:contact_methods, :alumni_positions).each { |alumnus| csv << row_for(alumnus) }
    end
  end

  private

  def row_for(alumnus)
    [
      alumnus.full_name,
      contacts(alumnus, "email"),
      contacts(alumnus, "phone"),
      alumnus.graduation_year,
      alumnus.nationality,
      alumnus.profession,
      positions(alumnus)
    ].map { |value| spreadsheet_safe(value) }
  end

  def contacts(alumnus, type)
    alumnus.contact_methods.select { |contact| contact.contact_type == type }.map(&:contact_value).join("; ")
  end

  def positions(alumnus)
    alumnus.alumni_positions.sort_by { |position| [ -position.start_year, position.id ] }.map { |position|
      "#{position.title} (#{position.start_year} – #{position.end_year || "to present"})"
    }.join("; ")
  end

  # People type these values themselves, so text a spreadsheet would run as a formula
  # is stored as plain text. Ordinary phone numbers such as +1 979-555-0100 are kept.
  def spreadsheet_safe(value)
    return value unless value.is_a?(String) && value.match?(FORMULA_START) && !value.match?(PHONE_NUMBER)

    "'#{value}"
  end
end
