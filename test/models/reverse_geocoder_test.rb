require "test_helper"

class ReverseGeocoderTest < ActiveSupport::TestCase
  PLACE = {
    "display_name" => "Cafe, 1, Main Street, Springfield, Illinois, 62701, United States",
    "address" => {
      "house_number" => "1", "road" => "Main Street", "city" => "Springfield",
      "state" => "Illinois", "postcode" => "62701", "country" => "United States"
    }
  }.freeze

  setup { ReverseGeocoder.seconds_between_requests = 0 }
  teardown { ReverseGeocoder.seconds_between_requests = 1 }

  test "asks for the place and shortens its address" do
    asked = nil
    address = answer(PLACE, ->(path, headers) { asked = [ path, headers ] }) { ReverseGeocoder.address_at(40.7, -74) }
    assert_equal "1 Main Street, Springfield, Illinois 62701, United States", address
    assert_includes asked.first, "lat=40.700000"
    assert_includes asked.first, "lon=-74.000000"
    assert_match(/\AcaptureWHERE/, asked.last["User-Agent"])
  end

  test "a place without a road uses its full name" do
    place = { "display_name" => "Lake Tahoe, United States", "address" => { "water" => "Lake Tahoe" } }
    assert_equal "Lake Tahoe, United States", answer(place) { ReverseGeocoder.address_at(1, 2) }
  end

  test "says when there is no address" do
    error = assert_raises(ReverseGeocoder::Error) do
      answer({ "error" => "Unable to geocode" }) { ReverseGeocoder.address_at(1, 2) }
    end
    assert_equal "No address was found for your location.", error.message
  end

  test "failures are logged without the coordinates" do
    {
      ->(*) { raise SocketError, "/reverse?lat=40.7" } => "SocketError",
      ->(*) { raise Net::ReadTimeout, "/reverse?lat=40.7" } => "Net::ReadTimeout",
      ->(*) { response(Net::HTTPTooManyRequests, "429", "40.7") } => "HTTP 429",
      ->(*) { response(Net::HTTPOK, "200", "<html>40.7") } => "JSON::ParserError"
    }.each do |reply, reason|
      log = StringIO.new
      error = stub(Rails, :logger, Logger.new(log)) do
        assert_raises(ReverseGeocoder::Error) { reply_with(reply) { ReverseGeocoder.address_at(40.7, 1) } }
      end
      assert_match(/unavailable/, error.message)
      assert_nil error.cause
      assert_includes log.string, reason
      assert_not_includes log.string, "40.7"
    end
  end

  test "lookups are spaced out" do
    ReverseGeocoder.seconds_between_requests = 0.2
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    answer(PLACE) { Array.new(3) { Thread.new { ReverseGeocoder.address_at(1, 2) } }.each(&:join) }
    assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, :>=, 0.4
  end

  private
    def answer(place, on_request = nil, &)
      reply_with(->(path, headers) {
        on_request&.call(path, headers)
        response(Net::HTTPOK, "200", place.to_json)
      }, &)
    end

    # Stands in for OpenStreetMap.
    def reply_with(reply, &)
      http = Object.new
      http.define_singleton_method(:get) { |path, headers| reply.call(path, headers) }
      stub(Net::HTTP, :start, ->(*, **, &block) { block.call(http) }, &)
    end

    def response(type, code, body)
      type.new("1.1", code, "").tap { |it| it.instance_variable_set(:@read, true); it.body = body }
    end
end
