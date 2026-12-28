# frozen_string_literal: true

module Treaty
  module Action
    module Versions
      # Adds the steps of a contract to the chain of `call!`: find the version, check the request, call the service,
      # check the response. An error stops the chain, so the service is not called if the request is rejected.
      #
      # @api private
      module Workspace
        private

        # Returns a {Result}, and calls `super` first, because it sets `@collection_of_versions`.
        def call!(context:, inventory:, version:, params:, **) # rubocop:disable Metrics/MethodLength
          super

          version_factory = Resolver.resolve!(
            specified_version: version,
            collection_of_versions: @collection_of_versions
          )

          validated_params = Request::Validator.validate!(
            params:,
            version_factory:
          )

          executor_result = Execution::Request.execute!(
            context:,
            inventory:,
            version_factory:,
            validated_params:
          )

          validated_response = Response::Validator.validate!(
            version_factory:,
            response_data: executor_result
          )

          Result.new(
            data: validated_response,
            status: version_factory.response_factory.status,
            version: version_factory.version
          )
        end
      end
    end
  end
end
