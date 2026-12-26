# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Validation
        # What a lambda can ask for in a certain place: the fields of the root and every object around the place, under
        # its name. If two have the same name, the nearest one wins. An element of an array stands under the name of
        # the array.
        #
        # The values are those that were sent, before `transform:`, `cast:` and `default:`, together with undeclared
        # ones. Only if the root of a response is an object and not a hash, its undeclared fields are not known.
        #
        # {Arguments} reads only the names a lambda accepts, so nothing is collected in advance.
        #
        # @api private
        class Inputs
          # @return [Symbol, nil] the name this place has for lambdas, `nil` for the root
          attr_reader :name

          # @param scope [Scope]
          def initialize(scope)
            @scope = scope
            @outer = scope.parent&.inputs
            # `:_self` is an element of an array without a name of its own.
            @name = scope.name == :_self ? @outer.name : scope.name
          end

          # @return [Array<Symbol>] the names of what was sent
          def keys
            @outer ? @outer.keys | [name] : sent.keys
          end

          # @param name [Symbol]
          # @return [Boolean] whether it was sent or is declared in the root
          def key?(name)
            return name == self.name || @outer.key?(name) if @outer

            sent.key?(name) || @scope.collection.names.include?(name)
          end

          # @param name [Symbol] a name that {#key?} knows
          # @return [Object, nil] `nil` if it is declared but was not sent
          def fetch(name)
            return name == self.name ? @scope.value : @outer.fetch(name) if @outer

            sent.fetch(name) if sent.key?(name)
          end

          private

          def sent
            @sent ||= @scope.validation.visible(@scope.fields)
          end
        end
      end
    end
  end
end
