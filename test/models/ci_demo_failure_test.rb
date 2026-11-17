require "test_helper"

# Intentionally failing test used to demonstrate a red CI run on a pull request.
# Do not merge.
class CiDemoFailureTest < ActiveSupport::TestCase
  test "demonstrates a failing CI check" do
    assert_equal 2, 1 + 2, "Intentional failure for the CI demo"
  end
end
