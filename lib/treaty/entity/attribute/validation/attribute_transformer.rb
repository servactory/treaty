# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Validation
        # Builds the value of one attribute in the result, in this order: `computed:` or what was sent, the block,
        # `transform:`, `cast:`, `default:`, `as:`.
        #
        # @api private
        class AttributeTransformer
          # @param attribute [Attribute::Base]
          def initialize(attribute)
            @attribute = attribute
            @options = attribute.option_orchestrator
            return unless attribute.nested?

            @validator = AttributeValidator.new(attribute)
            @block = attribute.collection_of_attributes.transformer
          end

          # Puts the value under the name of the attribute in the result, unless its condition is not met.
          #
          # @param scope [Scope] the place where the attribute stands
          # @param result [Hash]
          # @return [void]
          # @raise [Exceptions::Base]
          def transform(scope, result)
            return unless scope.included?(@attribute)

            value = value_for(scope)
            if value.equal?(Scope::MISSING)
              return unless scope.validation.missing_as_nil?

              value = nil
            end

            result[@options.target_name] = value
          end

          # @param scope [Scope]
          # @return [Object] the value or {Scope::MISSING}
          # @raise [Exceptions::Base]
          def value_for(scope)
            value = @options.computed ? computed_value(scope) : sent_value(scope)

            @options.default && absent?(value) ? default_value(scope) : value
          end

          private

          # `nil` counts as absent, just like a value that was left out.
          def absent?(value)
            value.nil? || value.equal?(Scope::MISSING)
          end

          # An absent value does not go through the block, `transform:` and `cast:`.
          def sent_value(scope)
            value = @options.incoming_value(scope.read(@attribute))
            return value if absent?(value)

            value = @block.transform(scope.nested(@attribute)) if @block
            @options.transform_value(value, scope)
          end

          # What the lambda returns goes through the block, `transform:` and `cast:`, unless it is `nil`.
          def computed_value(scope)
            computed = @options.computed
            value = computed.transform_value(nil, scope)
            return if value.nil?

            scope = computed.scope_for(scope)
            @options.transform_value(through_block(value, scope), scope)
          end

          # A default that turns out to be `nil` does not fill a required attribute.
          def default_value(scope)
            default = @options.default
            value = default.transform_value(nil, scope)

            if value.nil?
              @options.required.validate_value!(nil, scope) if required?(scope)
              return
            end

            through_block(value, default.scope_for(scope))
          end

          # `false` also with `computed:` and in an optional group for which nothing was sent.
          def required?(scope)
            @options.required.required? && !@options.computed && !GroupValidator.skips_attribute?(@attribute, scope)
          end

          # The block has not checked this value yet: it comes from `computed:` or `default:`.
          def through_block(value, scope)
            return value if @block.nil?

            scope.validation.check { @validator.validate_block!(value, scope) }
            @block.transform(scope.nested(@attribute))
          end
        end
      end
    end
  end
end
