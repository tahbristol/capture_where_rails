require "net/http"

# Finds street addresses with OpenStreetMap's Nominatim service.
#
# Usage policy: https://operations.osmfoundation.org/policies/nominatim/
# It asks for an identifying User-Agent, at most one request per second, and attribution
# (shown on the locations page).
class ReverseGeocoder
  # The lookup failed. The message is safe to show to users.
  class Error < StandardError; end

  ENDPOINT = ENV.fetch("NOMINATIM_URL", "https://nominatim.openstreetmap.org/reverse")
  USER_AGENT = "captureWHERE/3.0"
  NETWORK_ERRORS = [
    SocketError, SystemCallError, IOError, Timeout::Error, OpenSSL::SSL::SSLError,
    Net::ProtocolError, Net::HTTPBadResponse, JSON::ParserError
  ].freeze

  class_attribute :seconds_between_requests, default: 1

  @turn = Mutex.new
  @next_request_at = 0

  class << self
    # The street address nearest to the coordinates.
    def address_at(latitude, longitude)
      wait_for_turn
      place = fetch(latitude, longitude)
      raise Error, "No address was found for your location." if place["display_name"].blank?
      format_address(place)
    end

    private
      # Spaces requests out across threads. Relies on running a single process.
      def wait_for_turn
        @turn.synchronize do
          sleep [ @next_request_at - now, 0 ].max
          @next_request_at = now + seconds_between_requests
        end
      end

      def now
        Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end

      def fetch(latitude, longitude)
        uri = URI(ENDPOINT)
        uri.query = {
          "format" => "jsonv2", "lat" => format("%.6f", latitude), "lon" => format("%.6f", longitude),
          "accept-language" => "en"
        }.to_query
        options = { use_ssl: uri.scheme == "https", open_timeout: 5, read_timeout: 10 }
        response = Net::HTTP.start(uri.host, uri.port, **options) do |http|
          http.get(uri.request_uri, "User-Agent" => USER_AGENT)
        end
        fail_with "HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)
        JSON.parse(response.body)
      rescue *NETWORK_ERRORS => error
        fail_with error.class.name
      end

      # Logs only what went wrong, never the coordinates.
      def fail_with(reason)
        Rails.logger.error("Address lookup failed: #{reason}")
        raise Error, "Address lookup is unavailable right now. Please try again later.", cause: nil
      end

      # Shortens to "350 5th Avenue, New York, New York 10118, United States".
      def format_address(place)
        parts = place["address"] || {}
        return place["display_name"] if parts["road"].blank?

        town = parts.values_at("city", "town", "village", "hamlet", "county").find(&:present?)
        [
          parts.values_at("house_number", "road"),
          [ town ],
          parts.values_at("state", "postcode"),
          [ parts["country"] ]
        ].map { |line| line.compact_blank.join(" ") }.compact_blank.join(", ")
      end
  end
end
