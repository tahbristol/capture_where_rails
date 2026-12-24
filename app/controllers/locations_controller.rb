class LocationsController < ApplicationController
  TOO_MANY = -> { reject "Too many attempts. Please wait a while and try again.", :too_many_requests }

  rate_limit to: 20, within: 1.minute, by: -> { client_ip }, with: TOO_MANY, only: :create, name: "minute"
  rate_limit to: 200, within: 1.day, by: -> { client_ip }, with: TOO_MANY, only: :create, name: "day"

  def index
    @locations = Current.user.locations
  end

  def create
    @location = Current.user.locations.new(params.expect(location: %i[latitude longitude note]))
    return reject(@location.errors.full_messages.to_sentence, :unprocessable_content) if @location.invalid?

    @location.look_up_address
    @location.save!
    render status: :created, formats: :turbo_stream
  rescue ReverseGeocoder::Error => error
    reject error.message, :bad_gateway
  end

  def destroy
    # Scoped to the current user, so someone else's location looks like it doesn't exist.
    Current.user.locations.find(params[:id]).destroy!
    redirect_to locations_path, status: :see_other
  end

  private
    def reject(message, status)
      render "rejected", locals: { message: }, status:, formats: :turbo_stream
    end
end
