# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      # One declared attribute: its name, its type, its options and the attributes from its block. It never changes, so
      # an entity gives the same attributes to every contract that uses it.
      #
      # A subclass answers one question: whether an attribute is required if its author does not say.
      #
      # @abstract
      # @api private
      class Base
        # @return [Symbol] the key of the value in the data
        attr_reader :name

        # @return [String] the name with everything around it, such as `post.author` or `tags[]`. It starts where
        #   the attribute was declared: in an entity it does not know where the entity is used.
        attr_reader :path

        # @return [String] the file and the line of the declaration
        attr_reader :location

        # @return [Symbol] such as `:string`
        attr_reader :type

        # @return [Hash{Symbol => Hash}] options in their full form, as {OptionNormalizer} returns them
        attr_reader :options

        # @return [Integer] how many attributes are around this one, counted where it was declared
        attr_reader :nesting_level

        # @return [Integer] how many levels are inside, 0 without a block
        attr_reader :depth

        # @return [Collection] the attributes from the block
        attr_reader :collection_of_attributes

        # @return [OptionOrchestrator] the options in the form in which they are applied
        attr_reader :option_orchestrator

        # @return [String, nil] what the paths of the attributes from the block start with. The attributes of a group
        #   stand where the group does, so it is not a part of their paths.
        attr_reader :block_path

        # @param level [Collection] where the attribute is declared. It is not added there. It has no keyword: that
        #   would hide an option with the same name, and the author would not learn that there is no such option.
        # @param name [Symbol]
        # @param type [Symbol]
        # @param helpers [Array<Symbol>] `:required` or `:optional`
        # @param options [Hash]
        # @yield declares the attributes of an `object` or an `array`, see {Builder}
        # @raise [Exceptions::Definition] if the name, a helper, an option or the block is declared incorrectly
        def initialize(level, name, type, *helpers, **options, &block)
          @name = name
          @type = type
          @location = Treaty::Location.current

          place_on(level)
          Tools::DeclarationRules.check!(path:, name:, type:, helpers:, options:, block:)
          apply_options(helpers, options)
          build_block(&block)
          Tools::AttributeRules.check!(self, level)

          collection_of_attributes.freeze
          freeze
        end

        # @return [Boolean] whether the author wrote `:optional` or `required: false`. An attribute that is optional
        #   only by the rule of its side is not.
        def optional?
          @optional
        end

        # @return [Boolean] whether there are attributes from a block
        def nested?
          object_or_array? && collection_of_attributes.exists?
        end

        # @return [Boolean]
        def object_or_array?
          object? || array?
        end

        # @return [Boolean]
        def object?
          @type == :object
        end

        # @return [Boolean]
        def array?
          @type == :array
        end

        private

        # @!method required_by_default?
        #   @abstract
        #   @return [Boolean] whether the attribute is required without `:required` and `:optional`

        # Takes the paths from the level, which gets the attribute only once it is complete.
        def place_on(level)
          @nesting_level = level.nesting_level
          @path = level.path_to(@name)
          @block_path = level.group?(self) ? level.path : @path
        end

        # Puts helpers and options into one hash, adds `required:` if it is not there and checks the result.
        def apply_options(helpers, options)
          options = OptionNormalizer.normalize(HelperMapper.map(helpers).merge(options, declared_type_in(options)))

          # The rule of the side makes an attribute look as if the author had written `required:`.
          @optional = options.key?(:required) && options.dig(:required, :is) != true
          options[:required] ||= { is: required_by_default?, message: nil }

          @options = frozen_copy_of(options)
          @option_orchestrator = OptionOrchestrator.new(self)
          @option_orchestrator.validate_schema!
        end

        # `type: { message: "..." }` leaves out the type, because the attribute has it already.
        def declared_type_in(options)
          written = options[:type]

          written.is_a?(Hash) ? { type: { is: type, **written } } : {}
        end

        # Without a block the collection is empty and the depth is 0.
        def build_block(&block)
          @collection_of_attributes = Collection.new(self)
          Builder.new(self).instance_eval(&block) if block_given? && object_or_array?

          @depth = nested? ? collection_of_attributes.map(&:depth).max + 1 : 0
        end

        # Arrays and strings may belong to the application, which goes on changing them. An object of any other class is
        # not copied: a copy of a record is a new record.
        def frozen_copy_of(value)
          case value
          when Hash then value.transform_values { |nested| frozen_copy_of(nested) }.freeze
          when Array then value.map { |nested| frozen_copy_of(nested) }.freeze
          when String then value.frozen? ? value : value.dup.freeze
          else value
          end
        end
      end
    end
  end
end
