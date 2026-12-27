# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Validation
        # What a lambda can ask for in a certain place. {Option::Conditionals::Base} tells which names there are and
        # which values they have.
        #
        # {Arguments} asks only for the names a lambda accepts, so nothing is collected in advance.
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

          # @param name [Symbol]
          # @return [Boolean] whether it was sent or is declared in the root
          def key?(name)
            return name == self.name || @outer.key?(name) if @outer

            sent.key?(name) || @scope.collection.names.include?(name)
          end

          # @param name [Symbol]
          # @yield if it was not sent
          # @return [Object] the value or what the block returns
          def fetch(name, &block)
            return name == self.name ? @scope.value : @outer.fetch(name, &block) if @outer

            sent.fetch(name, &block)
          end

          # The hash of an inner place is not kept: every element of an array would hold a copy of the root. The root is
          # copied once, however deep the place is.
          #
          # @return [Hash{Symbol => Object}] everything that was sent. For the root it is the hash that all lambdas
          #   share, so it must not be changed.
          def to_h
            @outer ? @scope.root.inputs.to_h.merge(around) : sent.to_h
          end

          protected

          # The objects around this place and its own one. If two have the same name, the nearest wins.
          def around
            @outer ? @outer.around.merge(name => @scope.value) : {}
          end

          private

          # What was sent for the root: an inner place does not call it.
          def sent
            @sent ||= @scope.validation.visible(@scope.fields)
          end
        end
      end
    end
  end
end
