require "test_helper"

class SecurityTest < ActionDispatch::IntegrationTest
  test "changes need a CSRF token" do
    sign_up
    with_config(ActionController::Base, :allow_forgery_protection, true) do
      post login_path
      assert_response :unprocessable_content
      post signup_path
      assert_response :unprocessable_content
      post locations_path, params: { location: HERE }, as: :turbo_stream
      assert_response :unprocessable_content
      delete logout_path
      assert_response :unprocessable_content
      delete location_path(1)
      assert_response :unprocessable_content
    end
    assert_equal 1, Session.count
  end

  test "logins are rate limited" do
    codes = Array.new(11) { post login_path, params: { email: "a@example.com", password: "guess" } }
    assert_equal [ 422 ] * 10 + [ 429 ], codes
    get login_path
    assert_response :success
  end

  test "saves are rate limited, with a message in the page" do
    sign_up
    20.times { save_location }
    assert_response :created
    save_location
    assert_response :too_many_requests
    assert_select "turbo-stream[target=save-status] .field-error", /Too many attempts/
  end

  test "rate limits use the configured client IP header" do
    attempt = ->(ip, forwarded_for) do
      post login_path, headers: { "CF-Connecting-IP" => ip, "X-Forwarded-For" => forwarded_for }
    end
    with_config(Rails.configuration.x, :client_ip_header, "CF-Connecting-IP") do
      # Changing X-Forwarded-For doesn't get around the limit.
      codes = Array.new(11) { |n| attempt.call("203.0.113.1", "198.51.100.#{n}") }
      assert_equal [ 422 ] * 10 + [ 429 ], codes
      assert_equal 422, attempt.call("203.0.113.2", "198.51.100.1")
    end
  end

  test "security headers" do
    get login_path
    policy = response.headers["Content-Security-Policy"]
    assert_includes policy, "default-src 'self'"
    assert_includes policy, "frame-ancestors 'none'"
    assert_no_match(/unsafe/, policy)
    assert_equal "nosniff", response.headers["X-Content-Type-Options"]
    assert_equal "no-store", response.headers["Cache-Control"]
    assert_includes response.headers["Permissions-Policy"], "geolocation=(self)"
  end

  test "the login cookie is hidden from scripts and other sites" do
    sign_up
    cookie = Array(response.headers["Set-Cookie"]).join("\n").lines.grep(/\Asession_id=/).sole
    assert_match(/httponly/i, cookie)
    assert_match(/samesite=lax/i, cookie)
  end

  test "error pages match the app" do
    get "/404"
    assert_response :not_found
    assert_select "p", "We couldn't find that."
    get "/500"
    assert_response :internal_server_error
    assert_select ".brand", "captureWHERE"
  end
end
