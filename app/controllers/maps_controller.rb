class MapsController < ApplicationController
  def show
    @locations = Current.user.locations.mapped
    @unmapped_count = Current.user.locations.count - @locations.size
  end
end
