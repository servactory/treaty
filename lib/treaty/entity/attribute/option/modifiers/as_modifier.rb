# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Modifiers
          # The `as:` option: the name the attribute has in the result. The value does not change.
          #
          # In a request the client sends the name from the contract and the service receives the one from `as:`. In
          # a response the service returns the name from the contract and the client gets the one from `as:`. Lambdas
          # and errors use the name from the contract.
          #
          # Two attributes can get the same name if they have `if:` or `unless:` and the condition of only one of them
          # is met. If both are in the result, {Exceptions::Definition} is raised.
          #
          # @example
          #   request do
          #     string :user_id, as: :id
          #   end
          #
          #   response 200 do
          #     string :id, as: :user_id
          #   end
          #
          #   # { "user_id": "7" }
          #   # the service receives { id: "7" } and returns it
          #   # the client gets { "user_id": "7" }
          class AsModifier < Treaty::Entity::Attribute::Option::Base
            # @return [void]
            # @raise [Exceptions::Validation] if the name is not a `Symbol`
            def validate_schema!
              target = option_value

              return if target.is_a?(Symbol)

              raise Treaty::Exceptions::Validation,
                    I18n.t(
                      "treaty.attributes.modifiers.as.invalid_type",
                      attribute: @attribute_name,
                      type: target.class.to_s
                    )
            end

            # @return [Boolean] always `true`
            def transforms_name?
              true
            end

            # @return [Symbol] the name from `as:`
            def target_name
              option_value
            end
          end
        end
      end
    end
  end
end
