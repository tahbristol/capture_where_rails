require "test_helper"

class LocationsTest < ActionDispatch::IntegrationTest
  test "saving, listing and deleting" do
    sign_up
    save_location
    assert_response :created
    assert_select "turbo-stream[action=append][target=address-list] .street", "1 Main Street"
    assert_select "turbo-stream .area", "Springfield, Illinois 62701, United States"

    get locations_path
    assert_select "#address-list .postcard", 1
    assert_select ".postcard-bottom span", "coffee"
    assert_select ".stamp img[src^='https://tile.openstreetmap.org/']"
    assert_select "a[href='#{map_path}']"

    delete location_path(Location.sole)
    assert_redirected_to locations_path
    follow_redirect!
    assert_select ".postcard", 0
  end

  test "people cannot see or delete each other's locations" do
    sign_up
    save_location
    open_session do |other|
      sign_up "b@example.com", browser: other
      other.get locations_path
      other.assert_select ".postcard", 0
      other.get map_path
      other.assert_select "#map", 0
      other.delete location_path(Location.sole)
      other.assert_response :not_found
    end
    assert_equal 1, Location.count
  end

  test "anonymous visitors are turned away" do
    location = User.create!(email: "a@example.com", password: PASSWORD, password_confirmation: PASSWORD)
      .locations.create!(HERE.merge(address: ADDRESS))
    stub(ReverseGeocoder, :address_at, ->(*) { flunk "looked up an address" }) do
      get locations_path
      assert_redirected_to login_path
      get map_path
      assert_redirected_to login_path
      post locations_path, params: { location: HERE }, as: :turbo_stream
      assert_redirected_to login_path
      delete location_path(location)
      assert_redirected_to login_path
    end
    assert_equal 1, Location.count
  end

  [
    { latitude: 91 }, { longitude: -181 }, { latitude: "" }, { latitude: "40&key=x" }, { latitude: "NaN" },
    { note: "x" * 256 }
  ].each do |change|
    test "bad input is refused: #{change.inspect.truncate(40)}" do
      sign_up
      stub(ReverseGeocoder, :address_at, ->(*) { flunk "looked up an address" }) do
        post locations_path, params: { location: HERE.merge(change) }, as: :turbo_stream
      end
      assert_response :unprocessable_content
      assert_select "turbo-stream[target=save-status] .field-error", /Latitude|Longitude|Note/
      assert_equal 0, Location.count
    end
  end

  test "a request without a location is refused" do
    sign_up
    post locations_path, as: :turbo_stream
    assert_response :bad_request
  end

  test "a failed lookup saves nothing and says why" do
    sign_up
    save_location address: ->(*) { raise ReverseGeocoder::Error, "No address was found." }
    assert_response :bad_gateway
    assert_select "turbo-stream[target=save-status] .field-error", "No address was found."
    assert_equal 0, Location.count
  end

  test "notes and addresses are escaped" do
    sign_up
    script = "<script>alert(1)</script></template>"
    save_location note: script, address: script
    [ locations_path, map_path ].each do |path|
      get path
      assert_not_includes response.body, "<script>alert"
      assert_includes response.body, "&lt;script&gt;alert"
    end
  end

  test "the map has a pin for each location" do
    sign_up
    save_location
    get map_path
    assert_select "#map template", 1
    assert_select "template[data-latitude='40.7'][data-longitude='-74.0'][data-street='1 Main Street']"
  end

  test "locations without coordinates are listed, but not on the map" do
    sign_up
    User.sole.locations.new(address: "Old Street", note: "").save!(validate: false)
    get locations_path
    assert_select ".street", "Old Street"
    assert_select ".stamp-blank"
    get map_path
    assert_select ".alert", /1 saved location\s+isn't shown/
    assert_select "#map", 0
  end
end
