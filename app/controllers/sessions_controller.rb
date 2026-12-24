class SessionsController < ApplicationController
  layout "narrow"
  allow_anonymous only: %i[new create]
  before_action :redirect_if_logged_in, only: %i[new create]
  rate_limit to: 10, within: 1.minute, by: -> { client_ip }, only: :create, name: "minute"
  rate_limit to: 50, within: 1.hour, by: -> { client_ip }, only: :create, name: "hour"

  def new
  end

  def create
    # authenticate_by takes as long for an unknown email, so it doesn't reveal who has an account.
    if (user = User.authenticate_by(email: params[:email].to_s, password: params[:password].to_s.delete("\0")))
      log_in user
      redirect_to locations_path, success: "Welcome back, #{user.email}!", status: :see_other
    else
      flash.now[:alert] = "Login unsuccessful. Please check your email and password."
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    log_out
    redirect_to login_path, status: :see_other
  end
end
