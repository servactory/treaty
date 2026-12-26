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

# Contracts of a REST API for Rails: what an action accepts and what it answers, in several versions at once.
#
# - {Treaty::Action::Base} - a contract
# - {Treaty::Entity::Base} - a set of attributes to use in several contracts
# - {Treaty::Controller::DSL::ClassMethods#treaty} - an action that works by a contract
# - {Treaty::Exceptions::Rejection} - how to answer a request that was rejected
# - {Treaty::Configuration} - the settings
module Treaty; end

require "treaty/engine"
