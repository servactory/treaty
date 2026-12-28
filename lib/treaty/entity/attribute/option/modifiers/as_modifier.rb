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
          # Two attributes can get the same name only if each has `if:` or `unless:`, its own or that of its group.
          # {Exceptions::Definition} is raised while the contract is being loaded if one has no condition, and on
          # a request if the conditions of both are met.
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
            # @raise [Exceptions::Definition] if the name is not a `Symbol`
            def validate_schema!
              target = option_value

              return if target.is_a?(Symbol)

              reject_declaration!("treaty.attributes.modifiers.as.invalid_type", type: target.class.to_s)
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
