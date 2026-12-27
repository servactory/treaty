# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      # The options of one attribute: which of them check the value, which change it, and in what order.
      #
      # Any option takes part by its category and its position in {Option::Registry}. By name are known only those that
      # decide where the value comes from and how it is read.
      #
      # @api private
      class OptionOrchestrator
        # @return [Option::Conditionals::Base, nil] `if:` or `unless:`
        attr_reader :conditional

        # @return [Option::Validators::TypeValidator] always there, also without the option `type:`
        attr_reader :type

        # @return [Option::Validators::RequiredValidator]
        attr_reader :required

        # @return [Option::Modifiers::ComputedModifier, nil]
        attr_reader :computed

        # @return [Option::Modifiers::DefaultModifier, nil]
        attr_reader :default

        # @return [Symbol] the name of the attribute in the result
        attr_reader :target_name

        # @param attribute [Base]
        def initialize(attribute)
          @attribute = attribute
          @processors = build_processors
          @type, @required, @computed, @default, @cast, @transform =
            @processors.values_at(:type, :required, :computed, :default, :cast, :transform)

          sort_processors
        end

        # Checks how the options are declared.
        #
        # @return [void]
        # @raise [Exceptions::Definition] if there is no such option, if two options contradict each other, if one of
        #   them has a wrong value or if a constant `default:` does not suit the others
        def validate_schema!
          validate_known_options!
          validate_conditionals!

          @processors.each_value(&:validate_schema!)
          @default&.validate_with!(options_around_default)
        end

        # @param value [Object] what was sent for the attribute
        # @return [Object, nil] the value both passes work with, `nil` for an empty string that `cast:` cannot convert
        def incoming_value(value)
          @cast ? @cast.incoming_value(value) : value
        end

        # Checks what was sent. A value that `cast:` cannot convert is rejected here as well, unless `transform:` is
        # going to change it first.
        #
        # @param value [Object]
        # @param scope [Validation::Scope]
        # @return [void]
        # @raise [Exceptions::Base]
        def validate_value!(value, scope)
          @validators.each { |validator| validator.validate_value!(value, scope) }

          @cast.transform_value(value, scope) if @cast && @transform.nil?
        end

        # @param value [Object]
        # @param scope [Validation::Scope]
        # @return [Object] the value after all modifiers except `computed:` and `default:`, which do not change a value
        #   but give one
        # @raise [Exceptions::Base]
        def transform_value(value, scope)
          @modifiers.reduce(value) { |current_value, modifier| modifier.transform_value(current_value, scope) }
        end

        private

        # Modifiers do not include `computed:` and `default:`, which do not change a value but give one.
        def sort_processors
          @conditional = processors_of(Option::Registry.conditionals).first
          @validators = processors_of(Option::Registry.validators)
          @modifiers = processors_of(Option::Registry.modifiers) - [@computed, @default]
          @target_name = @modifiers.find(&:transforms_name?)&.target_name || @attribute.name
        end

        # Adds `type:` if the author has not written it: the type is always checked.
        def build_processors
          options = { type: nil, **@attribute.options }

          Option::Registry.all_options.each_with_object({}) do |option_name, processors|
            next unless options.key?(option_name)

            processors[option_name] = Option::Registry.processor_for(option_name).new(
              attribute_name: @attribute.name,
              attribute_path: @attribute.path,
              attribute_type: @attribute.type,
              option_schema: options.fetch(option_name)
            )
          end
        end

        # The default takes the place of what `cast:` and `transform:` give. The type after `cast:` is known, the one
        # after `transform:` is not. Without them the default has to be a value that could have been sent.
        def options_around_default
          return [@cast] if @cast

          @transform ? [] : @validators
        end

        # Those of the registered options that the attribute has, in the same order.
        def processors_of(registered)
          @processors.values_at(*registered.keys).compact
        end

        # {#build_processors} skips an unknown option, so it is reported here.
        def validate_known_options!
          unknown_options = @attribute.options.keys - Option::Registry.all_options

          return if unknown_options.empty?

          raise Treaty::Exceptions::Definition,
                I18n.t(
                  "treaty.attributes.options.unknown",
                  attribute: @attribute.path,
                  unknown: unknown_options.join(", "),
                  known: Option::Registry.all_options.join(", ")
                )
        end

        # An attribute can have either `if:` or `unless:`.
        def validate_conditionals!
          return if processors_of(Option::Registry.conditionals).size < 2

          raise Treaty::Exceptions::Definition,
                I18n.t("treaty.attributes.conditionals.mutual_exclusivity_error", attribute: @attribute.path)
        end
      end
    end
  end
end
