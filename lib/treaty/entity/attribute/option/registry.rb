# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        # The list of options an attribute can have. A new option is a subclass of {Option::Base} and a line at the end
        # of this file.
        #
        # An option is of one of three categories. A `:validator` checks the value, a `:modifier` changes it or gives
        # one, a `:conditional` decides whether the attribute takes part. Validators and modifiers run by `position`,
        # the lowest first, in whatever order the author of the contract writes them.
        #
        # The options are registered while this file is being loaded: an entity can be loaded before Rails has started.
        #
        # @api private
        class Registry
          class << self
            # @param option_name [Symbol] the name in its full form: `:inclusion`, not `:in`
            # @param processor_class [Class] a subclass of {Option::Base}
            # @param category [Symbol] `:validator`, `:modifier` or `:conditional`
            # @param position [Integer, nil] `nil` for a conditional, which runs before all others
            # @return [void]
            def register(option_name, processor_class, category:, position: nil)
              registry[option_name] = {
                processor_class:,
                category:,
                position:
              }
            end

            # @param option_name [Symbol]
            # @return [Class, nil] `nil` if there is no such option
            def processor_for(option_name)
              registry.dig(option_name, :processor_class)
            end

            # @param option_name [Symbol]
            # @return [Symbol, nil] `nil` if there is no such option
            def category_for(option_name)
              registry.dig(option_name, :category)
            end

            # @param option_name [Symbol]
            # @return [Integer, nil] `nil` for a conditional and if there is no such option
            def position_for(option_name)
              registry.dig(option_name, :position)
            end

            # @param option_name [Symbol]
            # @return [Boolean]
            def registered?(option_name)
              registry.key?(option_name)
            end

            # @return [Array<Symbol>] names in the order of registration
            def all_options
              registry.keys
            end

            # @return [Hash{Symbol => Class}] by position
            def validators
              registry.select { |_, info| info.fetch(:category) == :validator }
                      .sort_by { |_, info| info.fetch(:position) }
                      .to_h { |option_name, info| [option_name, info.fetch(:processor_class)] }
            end

            # @return [Hash{Symbol => Class}] by position
            def modifiers
              registry.select { |_, info| info.fetch(:category) == :modifier }
                      .sort_by { |_, info| info.fetch(:position) }
                      .to_h { |option_name, info| [option_name, info.fetch(:processor_class)] }
            end

            # @return [Hash{Symbol => Class}]
            def conditionals
              registry.select { |_, info| info.fetch(:category) == :conditional }
                      .transform_values { |info| info.fetch(:processor_class) }
            end

            private

            def registry
              @registry ||= {}
            end
          end

          register(:type, Validators::TypeValidator, category: :validator, position: 100)
          register(:required, Validators::RequiredValidator, category: :validator, position: 200)
          register(:inclusion, Validators::InclusionValidator, category: :validator, position: 300)
          register(:format, Validators::FormatValidator, category: :validator, position: 400)

          register(:transform, Modifiers::TransformModifier, category: :modifier, position: 500)
          register(:cast, Modifiers::CastModifier, category: :modifier, position: 600)
          register(:computed, Modifiers::ComputedModifier, category: :modifier, position: 700)
          register(:default, Modifiers::DefaultModifier, category: :modifier, position: 800)
          register(:as, Modifiers::AsModifier, category: :modifier, position: 900)

          register(:if, Conditionals::IfConditional, category: :conditional)
          register(:unless, Conditionals::UnlessConditional, category: :conditional)
        end
      end
    end
  end
end
