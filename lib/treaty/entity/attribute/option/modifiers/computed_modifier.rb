# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Modifiers
          # The `computed:` option: a lambda that builds the value from the other data.
          #
          # The lambda gets the fields of the root of the request, or of what the service returned, as they came:
          # before `transform:`, `cast:` and `default:`, together with those the contract does not declare.
          # `->(post:)` takes one of them, `->(**attributes)` all, under symbols. In an element of an array the lambda
          # sees the whole array, not its element.
          #
          # The result replaces whatever was sent for the attribute, `nil` too. It is not checked and may be of any
          # type. Mark the attribute `:optional`, otherwise data without it is rejected before the lambda runs.
          #
          # A failed lambda raises {Exceptions::Execution}: the client does not send this attribute and cannot fix it.
          # An exception that has a status in Rails, such as `ActiveRecord::RecordNotFound`, raises
          # {Exceptions::Rejection} with that status. If the option has a `message:`, both raise
          # {Exceptions::Validation} with it.
          #
          # @example
          #   object :user do
          #     string :first_name
          #     string :last_name
          #     string :full_name, :optional, computed: ->(user:) { "#{user[:first_name]} #{user[:last_name]}" }
          #   end
          #
          #   # { "user": { "first_name": "Ann", "last_name": "Lee" } }
          #   # the service receives { user: { first_name: "Ann", last_name: "Lee", full_name: "Ann Lee" } }
          class ComputedModifier < Treaty::Entity::Attribute::Option::Base
            # @return [void]
            # @raise [Exceptions::Validation] if the value does not respond to `call`
            def validate_schema!
              computed_lambda = option_value

              return if computed_lambda.respond_to?(:call)

              raise Treaty::Exceptions::Validation,
                    I18n.t(
                      "treaty.attributes.modifiers.computed.invalid_type",
                      attribute: @attribute_name,
                      type: computed_lambda.class
                    )
            end

            # @param _value [Object] what was sent for the attribute, ignored
            # @param root_data [Hash] all data of the request or of the response as it came
            # @return [Object] what the lambda returns
            # @raise [Exceptions::Base] if the lambda fails
            def transform_value(_value, root_data = {})
              run(
                "treaty.attributes.modifiers.computed.execution_error",
                with_symbol_keys(root_data),
                refuse: !custom_message.nil?
              )
            end

            private

            # Params of a controller have string keys, and arguments are looked up by symbols. Only the root is changed:
            # `symbolize_keys` of `HashWithIndifferentAccess` would also turn the nested hashes into plain ones.
            # If a name is there as a string and as a symbol, the symbol wins.
            def with_symbol_keys(root_data)
              strings, others = root_data.partition { |name, _value| name.is_a?(String) }

              strings.to_h { |name, value| [name.to_sym, value] }.merge(others.to_h)
            end
          end
        end
      end
    end
  end
end
