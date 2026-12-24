# The small map on each postcard: one OpenStreetMap tile, with the place marked on it.
# x and y are the place's pixel position on the tile.
MapStamp = Data.define(:url, :x, :y) do
  # Picks the zoom level whose tile shows the place nearest its middle.
  def self.at(latitude, longitude)
    MapStamp::ZOOMS.map { |zoom| on_tile(latitude, longitude, zoom) }.min_by(&:distance_from_middle)
  end

  def self.on_tile(latitude, longitude, zoom)
    tiles = 2**zoom
    # Web Mercator maps stop short of the poles.
    radians = latitude.clamp(-85.0511, 85.0511) * Math::PI / 180
    x = (longitude + 180) / 360.0 * tiles
    y = (1 - Math.asinh(Math.tan(radians)) / Math::PI) / 2 * tiles
    tile_x, tile_y = [ x, y ].map { |position| position.floor.clamp(0, tiles - 1) }

    new(
      url: "https://tile.openstreetmap.org/#{zoom}/#{tile_x}/#{tile_y}.png",
      x: ((x - tile_x) * MapStamp::TILE_SIZE).round,
      y: ((y - tile_y) * MapStamp::TILE_SIZE).round
    )
  end
  private_class_method :on_tile

  def distance_from_middle
    [ x, y ].map { |position| (position - MapStamp::TILE_SIZE / 2).abs }.max
  end
end

MapStamp::TILE_SIZE = 256
MapStamp::ZOOMS = [ 17, 16, 15, 14 ].freeze
