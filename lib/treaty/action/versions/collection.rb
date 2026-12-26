# frozen_string_literal: true

module Treaty
  module Action
    module Versions
      # The versions of one contract in the order of declaration. {DSL} decides which of them can stand together.
      #
      # @api private
      class Collection
        extend Forwardable

        # @!method <<(factory)
        #   @param factory [Factory]
        #   @return [Set<Factory>]
        # @!method map
        #   @yieldparam factory [Factory]
        #   @return [Array]
        # @!method find
        #   @yieldparam factory [Factory]
        #   @return [Factory, nil]
        # @!method select
        #   @yieldparam factory [Factory]
        #   @return [Set<Factory>]
        # @!method none?
        #   @yieldparam factory [Factory]
        #   @return [Boolean]
        def_delegators :@collection, :<<, :map, :find, :select, :none?

        def initialize
          @collection = Set.new
        end

        # @param previous [Factory] a version of this contract
        # @param factory [Factory] what to put in its place
        # @return [self]
        def replace(previous, factory)
          @collection = @collection.to_set { |declared| declared.equal?(previous) ? factory : declared }
          self
        end
      end
    end
  end
end
