require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
# require "active_job/railtie"
require "active_record/railtie"
# require "active_storage/engine"
require "action_controller/railtie"
# require "action_mailer/railtie"
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_view/railtie"
# require "action_cable/engine"
require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module CaptureWhere
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Errors are drawn by ErrorsController, so they match the rest of the app.
    config.exceptions_app = routes

    config.action_dispatch.default_headers["Permissions-Policy"] =
      "geolocation=(self), camera=(), microphone=()"

    # Header holding the visitor's IP address, for rate limits. Only set it if your host
    # always overwrites that header, or visitors could fake their address.
    config.x.client_ip_header = ENV["CLIENT_IP_HEADER"].presence

    # Don't generate system test files.
    config.generators.system_tests = nil
  end
end
