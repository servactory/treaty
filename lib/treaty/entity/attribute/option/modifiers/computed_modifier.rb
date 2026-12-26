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
          # `->(post:)` takes one of them, `->(**attributes)` all, under symbols. If the service returned an object and
          # not a hash, only its declared fields are there. In an element of an array the lambda sees the whole array,
          # not its element. Name the arguments there, `->(rows:)`: for `->(**attributes)` the whole root is copied for
          # every element, and how many keys it has is up to the client.
          #
          # The result replaces whatever was sent for the attribute. What was sent is not checked, so a required
          # attribute does not need it. The result then goes through `transform:` and `cast:`, and `default:` replaces
          # `nil`. It may be of any type, unless the attribute has a block or `cast:`: a result that does not suit them
          # is {Exceptions::Execution}.
          #
          # A failed lambda raises {Exceptions::Execution}: the client does not send this attribute and cannot fix it.
          # In a request an exception that has a status in Rails, such as `ActiveRecord::RecordNotFound`, raises
          # {Exceptions::Rejection} with that status, and if the option has a `message:`, any exception raises
          # {Exceptions::Validation} with it.
          #
          # @example
          #   object :user do
          #     string :first_name
          #     string :last_name
          #     string :full_name, computed: ->(user:) { "#{user[:first_name]} #{user[:last_name]}" }
          #   end
          #
          #   # { "user": { "first_name": "Ann", "last_name": "Lee" } }
          #   # the service receives { user: { first_name: "Ann", last_name: "Lee", full_name: "Ann Lee" } }
          class ComputedModifier < Treaty::Entity::Attribute::Option::Base
            # @return [void]
            # @raise [Exceptions::Definition] if the value does not respond to `call`
            def validate_schema!
              computed_lambda = option_value

              return if computed_lambda.respond_to?(:call)

              reject_declaration!("treaty.attributes.modifiers.computed.invalid_type", type: computed_lambda.class.to_s)
            end

            # @param _value [Object] what was sent for the attribute, ignored
            # @param scope [Validation::Scope]
            # @return [Object] what the lambda returns
            # @raise [Exceptions::Base] if the lambda fails
            def transform_value(_value, scope)
              run(
                scope,
                "treaty.attributes.modifiers.computed.execution_error",
                scope.root.inputs,
                refuse: !custom_message.nil?
              )
            end

            # @param scope [Validation::Scope]
            # @return [Validation::Scope] the same place for what the lambda returned: the client did not send it, so
            #   an error in it is not the fault of the client
            def scope_for(scope)
              return scope unless scope.fault.client?

              scope.with_fault(Treaty::Exceptions::Execution, "treaty.attributes.modifiers.computed.attribute_error")
            end
          end
        end
      end
    end
  end
end
