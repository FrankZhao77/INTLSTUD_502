require "test_helper"

class IsaPositionTest < ActiveSupport::TestCase
  test "requires a title" do
    assert_not IsaPosition.new.valid?
  end

  test "title is unique regardless of case" do
    position = IsaPosition.new(title: "president")
    assert_not position.valid?
    assert_includes position.errors[:title], "has already been taken"
  end

  test "cannot be deleted while alumni hold it" do
    position = isa_positions(:president)
    assert_not position.destroy
    assert IsaPosition.exists?(position.id)
  end
end
