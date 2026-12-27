# frozen_string_literal: true

module Treaty
  module Action
    module Request
      # The side of the request: params of the client are checked before the service is called, and what is wrong in
      # them the client has to fix. An attribute that was not sent does not reach the service, so it can tell it from
      # one sent as `null`.
      #
      # @api private
      class Validator < Treaty::Entity::Attribute::Validation::Base
        # @param params [Hash, ActionController::Parameters, nil] `nil` is the same as `{}`
        # @param version_factory [Versions::Factory]
        def initialize(params:, version_factory:)
          super(version_factory:)
          @params = params
        end

        # @return [Treaty::Entity::Attribute::Validation::Fault]
        def fault
          @fault ||= Treaty::Entity::Attribute::Validation::Fault.new(self, Treaty::Exceptions::Validation)
        end

        # @return [Boolean]
        def missing_as_nil?
          false
        end

        private

        # The attributes that this version declares for the side, an empty collection if there are none.
        def collection_of_attributes
          @version_factory.request_factory.collection_of_attributes
        end

        # What the client sent, with params of a controller as a hash and `{}` in place of `nil`.
        def data
          object_of(@params || {})
        end
      end
    end
  end
end
