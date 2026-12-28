# frozen_string_literal: true

module Treaty
  module Action
    module Inventory
      # Everything that one action provides, in the order of declaration.
      #
      # @api private
      class Collection
        extend Forwardable

        # @!method <<(item)
        #   @param item [Inventory]
        #   @return [Set<Inventory>]
        # @!method to_h
        #   @yieldparam item [Inventory]
        #   @yieldreturn [Array(Object, Object)] a key and a value
        #   @return [Hash]
        # @!method find
        #   @yieldparam item [Inventory]
        #   @return [Inventory, nil]
        # @!method empty?
        #   @return [Boolean]
        def_delegators :@collection, :<<, :to_h, :find, :empty?

        # Starts empty. For the service that is the same as no collection: it gets no `inventory:`.
        def initialize
          @collection = Set.new
        end

        # @return [Boolean]
        def exists?
          !empty?
        end

        # @return [Array<Symbol>]
        def names
          @collection.each_with_object([]) { |item, names| names << item.name }
        end
      end
    end
  end
end
