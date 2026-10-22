class UatContext < ActiveSupport::CurrentAttributes
  attribute :schema

  def self.active?
    schema.present?
  end
end
