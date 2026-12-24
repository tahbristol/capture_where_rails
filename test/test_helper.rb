ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

class ActiveSupport::TestCase
  parallelize(workers: :number_of_processors)

  setup { Rails.cache.clear } # rate limit counts

  # Runs the block with an object's method replaced, by a value or a callable.
  def stub(object, name, replacement)
    original = object.method(name)
    object.define_singleton_method(name) do |*args, **options, &block|
      replacement.respond_to?(:call) ? replacement.call(*args, **options, &block) : replacement
    end
    yield
  ensure
    object.define_singleton_method(name, original)
  end
end

class ActionDispatch::IntegrationTest
  PASSWORD = "correct horse battery"
  HERE = { latitude: 40.7, longitude: -74.0, note: "coffee" }.freeze
  ADDRESS = "1 Main Street, Springfield, Illinois 62701, United States"

  # Creates an account and logs this test's browser in to it.
  def sign_up(email = "a@example.com", browser: self)
    browser.post signup_path, params: {
      user: { email:, password: PASSWORD, password_confirmation: PASSWORD }
    }
    browser.assert_redirected_to locations_path
  end

  def save_location(address: ADDRESS, browser: self, **details)
    stub(ReverseGeocoder, :address_at, address) do
      browser.post locations_path, params: { location: HERE.merge(details) }, as: :turbo_stream
    end
  end

  # Runs the block with a setting changed.
  def with_config(object, name, value)
    original = object.public_send(name)
    object.public_send(:"#{name}=", value)
    yield
  ensure
    object.public_send(:"#{name}=", original)
  end
end
