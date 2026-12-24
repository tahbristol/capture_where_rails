Rails.application.configure do
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.img_src :self, :data, "https://tile.openstreetmap.org"
    policy.object_src :none
    policy.script_src :self
    policy.style_src :self
    policy.base_uri :none
    policy.form_action :self
    policy.frame_ancestors :none
  end

  # For the import map, and Turbo's progress bar styles.
  config.content_security_policy_nonce_generator = ->(_request) { SecureRandom.base64(16) }
  config.content_security_policy_nonce_directives = %w[script-src style-src]
end
