# frozen_string_literal: true

# Replaces the logger of Rails for every example. `log` is a `StringIO` with a line for every message: its severity and
# its text, without the time.
#
# @example
#   include_context "with the Rails log"
#
#   expect(log.string).to eq("INFO Hello\n")
RSpec.shared_context "with the Rails log" do
  let(:log) { StringIO.new }

  before do
    logger = Logger.new(log, formatter: ->(severity, _time, _program, text) { "#{severity} #{text}\n" })
    allow(Rails).to receive(:logger).and_return(logger)
  end
end
