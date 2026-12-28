# frozen_string_literal: true

# Stops the clock at 2025-01-15 10:30:00 UTC for every example, so that the time a service puts into its answer is
# known.
#
# @example
#   include_context "with frozen time"
RSpec.shared_context "with frozen time" do
  include ActiveSupport::Testing::TimeHelpers

  before { travel_to(Time.utc(2025, 1, 15, 10, 30)) }

  after { travel_back }
end
