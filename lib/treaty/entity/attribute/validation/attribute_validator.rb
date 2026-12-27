# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Validation
        # Checks what was sent for one attribute, in this order: its condition, whether there is a value to check,
        # its options, its block.
        #
        # @api private
        class AttributeValidator
          # @param attribute [Attribute::Base]
          def initialize(attribute)
            @attribute = attribute
            @options = attribute.option_orchestrator
            default = @options.default
            @filled_by_default = !default.nil? && !default.nil_value?
            @block = attribute.collection_of_attributes.validator if attribute.nested?
          end

          # @param scope [Scope] the place where the attribute stands
          # @return [void]
          # @raise [Exceptions::Base]
          def validate!(scope)
            return scope.validation.defer(self, scope) if @options.conditional

            validate_value!(scope)
          end

          # Called by {Base#check} when it is the turn of the attribute with a condition.
          #
          # @param (see #validate!)
          # @return [void]
          # @raise [Exceptions::Base]
          def validate_deferred!(scope)
            validate_value!(scope) if scope.included?(@attribute)
          end

          # Checks what was sent, whatever the condition says. An element of an array is checked this way: it always
          # takes part.
          #
          # @param (see #validate!)
          # @return [void]
          # @raise [Exceptions::Base]
          def validate_value!(scope)
            return if @options.computed

            value = @options.incoming_value(value_from(scope))
            # Whether a lambda fills the attribute is known only when it runs, while the result is being built.
            return if value.nil? && @filled_by_default

            @options.validate_value!(value, scope)
            validate_nested!(value, scope)
          end

          # Checks a value that was not sent but comes from `default:` or `computed:`. It has to suit the type,
          # including the class from `type:`, and the block. The other options do not check it.
          #
          # @param value [Object]
          # @param scope [Scope]
          # @return [void]
          # @raise [Exceptions::Base]
          def validate_block!(value, scope)
            value = scope.unwrap(@attribute, value)
            @options.type.validate_value!(value, scope)

            validate_nested!(value, scope)
          end

          private

          # `nil` if nothing was sent, unless the side makes an error of it in {Base#missing!}.
          def value_from(scope)
            value = scope.read(@attribute)
            return value unless value.equal?(Scope::MISSING)

            scope.validation.missing!(scope, @attribute.name)
            nil
          end

          # `nil` is skipped: the options have already decided whether it is allowed.
          def validate_nested!(value, scope)
            @block.validate!(scope.nest(@attribute, value)) if @block && !value.nil?
          end
        end
      end
    end
  end
end
