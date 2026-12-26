# frozen_string_literal: true

# Runs every example with the process in New York and `Time.zone` in Kolkata, and puts both zones back afterwards.
# A value that comes from the zone of the server or from the zone of the application then differs from the expected one.
#
# @example
#   include_context "with different time zones"
RSpec.shared_context "with different time zones" do
  around do |example|
    process_zone = ENV.fetch("TZ", nil)
    ENV["TZ"] = "America/New_York"
    Time.use_zone("Asia/Kolkata") { example.run }
  ensure
    ENV["TZ"] = process_zone
  end
end
