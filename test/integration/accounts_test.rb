require "test_helper"

class AccountsTest < ActionDispatch::IntegrationTest
  test "signing up logs in and hashes the password" do
    sign_up "New@Example.com"
    follow_redirect!
    assert_response :success
    assert_select ".alert-success", "Account created for new@example.com."
    assert_not_includes User.sole.password_digest, PASSWORD
  end

  {
    { email: "nope" } => "Email is invalid",
    { password: "short", password_confirmation: "short" } => "Password is too short (minimum is 10 characters)",
    { password: "x" * 73, password_confirmation: "x" * 73 } => "Password is too long",
    { password: "a\0" * 9, password_confirmation: "a\0" * 9 } => "Password is too short (minimum is 10 characters)",
    { password_confirmation: "different" } => "Password confirmation doesn't match Password",
    { password_confirmation: "" } => "Password confirmation doesn't match Password"
  }.each do |change, message|
    test "signing up with #{change.keys.join(" and ")} #{change.values.first.inspect} is refused" do
      details = { email: "a@example.com", password: PASSWORD, password_confirmation: PASSWORD }
      post signup_path, params: { user: details.merge(change) }
      assert_response :unprocessable_content
      assert_select ".field-error", /#{Regexp.escape(message)}/
      assert_equal 0, User.count
    end
  end

  test "a taken email is refused in any case" do
    sign_up "a@example.com"
    details = { email: "A@example.com", password: PASSWORD, password_confirmation: PASSWORD }
    open_session do |visitor|
      visitor.post signup_path, params: { user: details }
      visitor.assert_select ".field-error", "Email has already been taken"
    end
  end

  test "a sign-up that loses a race for an email is refused" do
    sign_up "a@example.com"
    rival = User.new(email: "a@example.com", password: PASSWORD, password_confirmation: PASSWORD)
    rival.define_singleton_method(:save) { save!(validate: false) }
    stub(User, :new, rival) do
      open_session do |visitor|
        visitor.post signup_path, params: { user: { email: "a@example.com" } }
        visitor.assert_select ".field-error", "Email has already been taken"
      end
    end
  end

  test "logging in and out" do
    sign_up
    delete logout_path
    assert_redirected_to login_path
    assert_equal 0, Session.count

    post login_path, params: { email: " A@example.com", password: PASSWORD }
    assert_redirected_to locations_path
    get login_path
    assert_redirected_to locations_path

    get logout_path
    assert_response :not_found
    delete logout_path
    get locations_path
    assert_redirected_to login_path
  end

  test "a copied cookie stops working after logging out" do
    sign_up
    stolen = cookies[:session_id]
    delete logout_path
    cookies[:session_id] = stolen
    get locations_path
    assert_redirected_to login_path
  end

  test "a failed login doesn't reveal whether the account exists" do
    sign_up
    pages = %w[a@example.com unknown@example.com].map do |email|
      open_session do |visitor|
        visitor.post login_path, params: { email:, password: "wrong password" }
        visitor.assert_response :unprocessable_content
        visitor.assert_select ".alert", "Login unsuccessful. Please check your email and password."
        visitor.get locations_path
        visitor.assert_redirected_to login_path
      end
    end
    assert_equal 2, pages.size
  end

  test "odd login details are refused" do
    [ {}, { email: "a\0@example.com", password: "a\0" }, { email: { a: 1 }, password: [ 1 ] } ].each do |details|
      post login_path, params: details
      assert_response :unprocessable_content
    end
  end

  test "the home page leads to the right place" do
    get root_path
    assert_redirected_to signup_path
    sign_up
    get root_path
    assert_redirected_to locations_path
  end
end
