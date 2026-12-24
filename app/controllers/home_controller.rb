class HomeController < ApplicationController
  allow_anonymous

  def show
    redirect_to logged_in? ? locations_path : signup_path
  end
end
