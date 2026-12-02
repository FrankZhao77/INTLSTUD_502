require "application_system_test_case"

class BrowserSessionIsolationTest < ApplicationSystemTestCase
  test "reset clears cookies and local storage on every visited app origin" do
    visit login_path
    port = URI.parse(page.current_url).port
    origins = [ "http://127.0.0.1:#{port}", "http://localhost:#{port}" ]

    origins.each do |origin|
      visit "#{origin}#{login_path}"
      page.execute_script(<<~JS)
        document.cookie = "isolation_probe=1; path=/";
        localStorage.setItem("isolation_probe", "1");
      JS
      assert_includes page.evaluate_script("document.cookie"), "isolation_probe=1"
      assert_equal "1", page.evaluate_script("localStorage.getItem('isolation_probe')")
    end

    Capybara.reset_sessions!

    assert_empty page.driver.browser.execute_cdp("Storage.getCookies").fetch("cookies")
    origins.each do |origin|
      visit "#{origin}#{login_path}"
      assert_nil page.evaluate_script("localStorage.getItem('isolation_probe')")
      refute_includes page.evaluate_script("document.cookie"), "isolation_probe=1"
    end
  end
end
