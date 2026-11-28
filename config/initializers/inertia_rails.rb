# frozen_string_literal: true

InertiaRails.configure do |config|
  config.version = ViteRuby.digest
  # Encrypts page data in the browser's history, so pressing Back after signing
  # out doesn't show private pages. It needs a secure context (https or
  # localhost), which the Docker test browser at http://rails:45678 isn't.
  config.encrypt_history = !Rails.env.test?
  config.always_include_errors_hash = true
  config.use_script_element_for_initial_page = true
  config.use_data_inertia_head_attribute = true
  config.server_head = true
  config.convert_fragment_redirects = true
end
