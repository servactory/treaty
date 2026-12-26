# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Conditionals
          # The `if:` option: the attribute takes part only if the lambda returns a true value. {Base} tells what
          # the lambda sees and what happens if it fails.
          #
          # An attribute cannot have both `if:` and `unless:`.
          #
          # @example
          #   object :post do
          #     string :status, in: %w[draft published]
          #     string :published_at, cast: :datetime, if: ->(post:) { post[:status] == "published" }
          #   end
          #
          #   # { "post": { "status": "draft", "published_at": "soon" } }
          #   # the service receives { post: { status: "draft" } }
          #
          #   # { "post": { "status": "published" } }
          #   # raises Validation: Attribute 'post.published_at' is required but was not provided or is empty
          class IfConditional < Treaty::Entity::Attribute::Option::Conditionals::Base
            # @return [void]
            # @raise [Exceptions::Validation] if the value does not respond to `call`
            def validate_schema!
              conditional_lambda = option_value

              return if conditional_lambda.respond_to?(:call)

              raise Treaty::Exceptions::Validation,
                    I18n.t(
                      "treaty.attributes.conditionals.if.invalid_type",
                      attribute: @attribute_name,
                      type: conditional_lambda.class.to_s
                    )
            end

            # @param scope [Validation::Scope] the place where the attribute stands
            # @return [Boolean] whether the attribute takes part
            # @raise [Exceptions::Base] if the lambda fails
            def met?(scope)
              truthy?(scope, "treaty.attributes.conditionals.if.evaluation_error")
            end
          end
        end
      end
    end
  end
end
