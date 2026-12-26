# frozen_string_literal: true

require "forwardable"

module Treaty
  module Entity
    module Attribute
      # The attributes of one level: of the root of a side or an entity, or of the block of an attribute.
      #
      # The level gives `:_self` its meaning. Directly in an array it is the element, anywhere else `object :_self` is
      # a group, whose attributes stand on the same level as the group itself.
      #
      # @api private
      class Collection
        extend Forwardable

        # @!method map
        #   @yieldparam attribute [Base]
        #   @return [Array]
        # @!method each
        #   @yieldparam attribute [Base]
        #   @return [Set<Base>]
        # @!method reject
        #   @yieldparam attribute [Base]
        #   @return [Set<Base>]
        # @!method size
        #   @return [Integer]
        # @!method find
        #   @yieldparam attribute [Base]
        #   @return [Base, nil]
        # @!method first
        #   @return [Base, nil]
        # @!method empty?
        #   @return [Boolean]
        # @!method to_a
        #   @return [Array<Base>] in the order of declaration
        def_delegators :@collection,
                       :map, :each,
                       :reject, :size,
                       :find, :first,
                       :empty?, :to_a

        # @return [Base, nil] the attribute whose block these attributes stand in, `nil` for a root
        attr_reader :container

        # @param container [Base, nil] see {#container}
        def initialize(container = nil)
          @container = container
          @collection = Set.new
        end

        # @param attribute [Base]
        # @return [self]
        # @raise [Exceptions::Definition] if the attribute cannot stand on this level
        def <<(attribute)
          Tools::CollectionRules.check!(self, attribute)

          @collection << attribute
          self
        end

        # @param previous [Base] an attribute of this level
        # @param attribute [Base] what to put in its place
        # @return [self]
        # @raise (see #<<)
        def replace(previous, attribute)
          Tools::CollectionRules.check!(self, attribute, replaced: previous)

          @collection = @collection.to_set { |declared| declared.equal?(previous) ? attribute : declared }
          self
        end

        # @return [Integer] how many attributes are around this level, 0 for a root
        def nesting_level
          @container.nil? ? 0 : @container.nesting_level + 1
        end

        # @return [String, nil] such as `post.author`, `tags[]` for the elements of an array, `nil` for a root
        def path
          elements? ? "#{@container.block_path}[]" : @container&.block_path
        end

        # @param name [Symbol] an attribute of this level
        # @return [String] such as `post.author`, for `:_self` of an array `tags[]`
        def path_to(name)
          return path if elements? && name == :_self

          [path, name].compact.join(".")
        end

        # @return [Boolean]
        def exists?
          !empty?
        end

        # @return [Boolean] whether the attributes stand directly in an array
        def elements?
          !@container.nil? && @container.array?
        end

        # @return [Base, nil] `:_self` of an array, `nil` if the elements have attributes of their own
        def element
          first if elements? && size == 1 && first.name == :_self
        end

        # @param attribute [Base] an attribute of this level
        # @return [Boolean]
        def group?(attribute)
          attribute.name == :_self && attribute.object? && !elements?
        end

        # @return [Array<Array(Base, Array<Base>)>] every attribute with a name of its own on this level and the groups
        #   it stands in, from the outer one to the inner one
        def fields
          @collection.flat_map { |attribute| fields_of(attribute) }
        end

        # @param attribute [Base] an attribute that stands on this level or is going to
        # @return [Array<Array(Base, Array<Base>)>] its part of {#fields}: itself or, if it is a group, its attributes
        def fields_of(attribute)
          return [[attribute, []]] unless group?(attribute)

          attribute.collection_of_attributes.fields.map { |field, groups| [field, [attribute, *groups]] }
        end

        # @return [Array<Symbol>] the names of {#fields}
        def names
          @names ||= fields.map { |field, _groups| field.name }.uniq
        end

        # @return [Array<Array>] those of {#fields} that get the same name in the result, one list for a name
        def namesakes
          fields.group_by { |field, _groups| field.option_orchestrator.target_name }.values.reject(&:one?)
        end

        # What checks this level. {#freeze} builds it, so requests only read it.
        #
        # @return [Validation::NestedObjectValidator, Validation::NestedArrayValidator]
        def validator
          @validator ||=
            elements? ? Validation::NestedArrayValidator.new(self) : Validation::NestedObjectValidator.new(self)
        end

        # What builds the result of this level. {#freeze} builds it, like {#validator}.
        #
        # @return [Validation::NestedObjectTransformer, Validation::NestedArrayTransformer]
        def transformer
          @transformer ||=
            elements? ? Validation::NestedArrayTransformer.new(self) : Validation::NestedObjectTransformer.new(self)
        end

        # Closes the level: no attribute can be added to it. Everything it remembers is built first, because a frozen
        # object cannot remember anything.
        #
        # @return [self]
        def freeze
          names
          validator
          transformer
          @collection.freeze

          super
        end
      end
    end
  end
end
