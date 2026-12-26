# frozen_string_literal: true

# Gives an option the place in the data that it gets from the handler, so that one option can be checked without
# a contract around it.
#
# @example
#   validator.validate_value!("archived", build_scope)
#   conditional.met?(build_scope({ post: { status: "draft" } }))
module ScopeHelper
  # @param data [Hash] what a client sent
  # @return [Treaty::Entity::Attribute::Validation::Scope] the root of a request without declared attributes
  def build_scope(data = {})
    request = Treaty::Action::Request::Validator.new(params: data, version_factory: nil)

    Treaty::Entity::Attribute::Validation::Scope.new(
      request,
      request.fault,
      data,
      Treaty::Entity::Attribute::Collection.new
    )
  end
end

RSpec.configure do |config|
  config.include ScopeHelper
end
