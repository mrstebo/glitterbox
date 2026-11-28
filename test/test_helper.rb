ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "test_helpers/session_test_helper"

# Build the frontend once, before the tests fork into parallel workers. Otherwise
# every worker notices the build is stale and tries to rebuild it at the same
# time, and Vite only lets one build run at once. (It skips this if nothing changed.)
ViteRuby.commands.build if ViteRuby.config.auto_build

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Rate limits count in the cache, so start every test with an empty one.
    setup { Rails.cache.clear }
  end
end
