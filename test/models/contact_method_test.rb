require "test_helper"

class ContactMethodTest < ActiveSupport::TestCase
  test "rejects an unknown contact type" do
    contact = ContactMethod.new(alumnus: alumni(:amir), contact_type: "fax", contact_value: "123")
    assert_not contact.valid?
    assert_includes contact.errors.attribute_names, :contact_type
  end

  test "rejects an invalid email value" do
    contact = ContactMethod.new(alumnus: alumni(:name_only), contact_type: "email", contact_value: "john@")
    assert_not contact.valid?
    assert_includes contact.errors.attribute_names, :contact_value
  end

  test "allows only one primary contact per type" do
    contact = ContactMethod.new(alumnus: alumni(:amir), contact_type: "email",
                                contact_value: "second@example.com", is_primary: true)
    assert_not contact.valid?
    assert contact.tap { |c| c.is_primary = false }.valid?
  end

  test "database enforces one primary contact per type" do
    assert_raises(ActiveRecord::RecordNotUnique) do
      contact_methods(:amir_phone).update_columns(contact_type: "email", is_primary: true)
    end
  end
end
