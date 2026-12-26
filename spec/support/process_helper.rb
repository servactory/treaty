# frozen_string_literal: true

require "open3"

# Runs a script in a process of its own, for what the suite cannot show: the sandbox has already loaded all of Rails.
#
# @example
#   run_ruby('require "treaty"; puts Treaty::VERSION::STRING')
module ProcessHelper
  LIB = File.expand_path("../../lib", __dir__)
  private_constant :LIB

  # @param script [String]
  # @param arguments [Array<String>] `ARGV` of the script
  # @return [String] what the script printed
  # @raise [RuntimeError] if the script failed
  def run_ruby(script, *arguments)
    output, errors, status = Open3.capture3(RbConfig.ruby, "-I", LIB, "-e", script, *arguments)
    raise "The script failed:\n#{errors}" unless status.success?

    output
  end
end

RSpec.configure do |config|
  config.include ProcessHelper
end
