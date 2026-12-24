class UsersController < ApplicationController
  layout "narrow"
  allow_anonymous
  before_action :redirect_if_logged_in
  rate_limit to: 10, within: 1.hour, by: -> { client_ip }, only: :create

  def new
    @user = User.new
  end

  def create
    @user = User.new(params.expect(user: %i[email password password_confirmation]))
    if save_user
      log_in @user
      redirect_to locations_path, success: "Account created for #{@user.email}.", status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  private
    def save_user
      @user.save
    rescue ActiveRecord::RecordNotUnique # someone signed up with this email a moment ago
      @user.errors.add(:email, :taken)
      false
    end
end
