# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Validators
          # The `required:` option: the attribute must be filled.
          #
          # `nil`, `""`, `[]` and `{}` are not filled. `" "`, `0` and `false` are.
          #
          # `:required` is short for `required: true`, and `:optional` for `required: false`. Without either
          # an attribute is required in a `request` block and in an entity, and optional in a `response` block.
          #
          # @example
          #   string :title, required: { is: true, message: "Enter a title" }
          #   string :subtitle, :optional
          #
          #   # { "title": "" }
          #   # raises Validation: Enter a title
          class RequiredValidator < Treaty::Entity::Attribute::Option::Base
            # Any value is allowed. Anything but `true` makes the attribute optional.
            #
            # @return [void]
            def validate_schema!; end

            # @param value [Object]
            # @return [void]
            # @raise [Exceptions::Validation] if the attribute is required and the value is not filled
            def validate_value!(value)
              return unless required?
              return if present?(value)

              reject!("treaty.attributes.validators.required.blank", value:)
            end

            private

            def required?
              return false if @option_schema.nil?

              option_value == true
            end

            def present?(value)
              return false if value.nil?
              return false if value.respond_to?(:empty?) && value.empty?

              true
            end
          end
        end
      end
    end
  end
end
