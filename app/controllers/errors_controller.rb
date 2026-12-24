class ErrorsController < ActionController::Base
  layout "narrow"
  skip_forgery_protection

  MESSAGES = {
    404 => "We couldn't find that.",
    422 => "That page is out of date. Please go back, reload it and try again.",
    429 => "Too many attempts. Please wait a while and try again."
  }.freeze

  def show
    status = params[:status].to_i
    @title = Rack::Utils::HTTP_STATUS_CODES.fetch(status, "Error")
    @message = MESSAGES.fetch(status, "Something went wrong. Please try again.")
    render status:, formats: :html
  end
end
