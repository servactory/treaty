# frozen_string_literal: true

module Treaty
  module Action
    module Versions
      # What `delegate_to` names: a service and the method to call. Whether a class named by a string exists and whether
      # it has the method becomes known on a request: loading a contract does not load its services.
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

        def pair?(executor)
          executor.is_a?(Hash) && executor.size == 1 && executor.each_value.all?(Symbol)
        end

        def validate!
          case @executor
          when Proc, Module then nil
          when String, Symbol then reject!("treaty.execution.executor_empty") if @executor.empty?
          else reject!("treaty.execution.executor_invalid_type", type: @executor.class.to_s)
          end
        end

        def reject!(key, **details)
          raise Treaty::Exceptions::Definition, I18n.t(key, **details)
        end
      end
    end
  end
end
