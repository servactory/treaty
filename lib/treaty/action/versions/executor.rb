# frozen_string_literal: true

module Treaty
  module Action
    module Versions
      # What `delegate_to` names: a service and the method to call. Neither is looked up here, see {Factory#delegate_to}
      # for when a missing one is found.
      #
      # @api private
      class Executor
        # @return [Proc, Module, String, Symbol] the service as it is written in the contract
        attr_reader :executor

        # @return [Symbol]
        attr_reader :method

        # @param executor [Proc, Module, String, Symbol, Hash] a string or a symbol is the name of a class or its path,
        #   such as `"posts/create_service"`. A hash holds one service and the name of its method.
        # @param method [Symbol] is not used for a lambda, for a service of Servactory and if `executor` is a hash
        # @raise [Exceptions::Definition] if the service is of another kind or its name is empty
        def initialize(executor, method)
          executor, method = executor.first if pair?(executor)

          @executor = executor.is_a?(String) ? executor.dup.freeze : executor
          @method = method

          validate!
          freeze
        end

        private

        # Whether it is a hash such as `{ Posts::CreateService => :perform }`: one service and a symbol for its method.
        def pair?(executor)
          executor.is_a?(Hash) && executor.size == 1 && executor.each_value.all?(Symbol)
        end

        # Rejects an empty name and what cannot be a service. Whether a named class exists is checked only on a request.
        def validate!
          case @executor
          when Proc, Module then nil
          when String, Symbol then reject!("treaty.execution.executor_empty") if @executor.empty?
          else reject!("treaty.execution.executor_invalid_type", type: @executor.class.to_s)
          end
        end

        # Raises {Exceptions::Definition} with the text under the key.
        def reject!(key, **details)
          raise Treaty::Exceptions::Definition, I18n.t(key, **details)
        end
      end
    end
  end
end
