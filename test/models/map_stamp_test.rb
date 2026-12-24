require "test_helper"

class MapStampTest < ActiveSupport::TestCase
  test "shows the place" do
    stamp = MapStamp.at(40.7484, -73.9857) # the Empire State Building
    assert_equal "https://tile.openstreetmap.org/17/38598/49263.png", stamp.url
    assert_equal [ 161, 115 ], [ stamp.x, stamp.y ]
  end

  test "stays on the map" do
    [ [ 90, 180 ], [ -90, -180 ], [ 0, 0 ] ].each do |latitude, longitude|
      stamp = MapStamp.at(latitude, longitude)
      zoom, x, y = stamp.url.scan(/\d+/).map(&:to_i)
      assert_includes 0...2**zoom, x
      assert_includes 0...2**zoom, y
      assert_includes 0..256, stamp.x
      assert_includes 0..256, stamp.y
    end
  end
end
