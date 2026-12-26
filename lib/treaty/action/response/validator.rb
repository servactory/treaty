# frozen_string_literal: true

module Treaty
  module Action
    module Response
      # The side of the response: what the service returned is checked before the client gets it. The client cannot fix
      # it, so an error is {Exceptions::Execution} and names the contract, which its backtrace does not show.
      # An attribute the service left out is `nil`: the client gets every declared one.
      #
      # @api private
      class Validator < Treaty::Entity::Attribute::Validation::Base
        # @param version_factory [Versions::Factory]
        # @param response_data [Hash, ActionController::Parameters]
        def initialize(version_factory:, response_data: {})
          super(version_factory:)
          @response_data = response_data
        end

        # @return [Treaty::Entity::Attribute::Validation::Fault]
        def fault
          @fault ||= Treaty::Entity::Attribute::Validation::Fault.new(
            self,
            Treaty::Exceptions::Execution,
            "treaty.response.data.attribute_error"
          )
        end

        # @return [Boolean]
        def missing_as_nil?
          true
        end

        private

        def collection_of_attributes
          @version_factory.response_factory.collection_of_attributes
        end

        def data
          data = object_of(@response_data)
          return data if object?(data)

          raise Treaty::Exceptions::Execution,
                I18n.t("treaty.response.data.invalid_type", **contract, type: @response_data.class.to_s)
        end
      end
    end
  end
end
