# frozen_string_literal: true

require "forwardable"
require "uri"

require "zeitwerk"

require "rails"
require "active_support/all"

loader = Zeitwerk::Loader.for_gem
loader.inflector.inflect(
  "dsl" => "DSL"
)
loader.setup

module Treaty; end

require "treaty/engine"
