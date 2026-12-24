class ApplicationController < ActionController::Base
  include Authentication

  before_action :no_store
  add_flash_types :success

  private
    # The address that rate limits are counted against.
    def client_ip
      header = Rails.configuration.x.client_ip_header
      (header && request.headers[header].presence) || request.remote_ip
    end
end
