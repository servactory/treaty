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
        def_delegators :@collection, :<<, :map, :find, :select

        # Starts empty for a subclass of a contract too: versions are not inherited.
        def initialize
          @collection = Set.new
        end
      end
    end
  end
end
