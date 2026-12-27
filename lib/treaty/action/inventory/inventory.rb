# frozen_string_literal: true

module Treaty
  module Action
    module Inventory
      # One `provide` of an action: a name and the source of its value.
      #
      # @api private
      class Inventory
        # @return [Symbol]
        attr_reader :name

        # @return [Symbol, Proc, Object]
        attr_reader :source

        # @param name [Symbol]
        # @param source [Symbol, Proc, Object] see {Factory#provide}
        # @raise [Exceptions::Definition] if the name is empty or reserved, or if the source is `nil`
        def initialize(name:, source:)
          validate_name!(name)
          reject!("treaty.inventory.source_required") if source.nil?

          @name = name
          @source = source
        end

        # Asks the source anew every time, {Executor::Inventory} keeps the value.
        #
        # @param context [Object, nil] the controller
        # @return [Object]
        # @raise [Exceptions::Rejection] if the source refuses, or if it fails with an exception that has a status in
        #   Rails
        # @raise [Exceptions::Execution] if the source fails otherwise, also if the controller has no such method
        def evaluate(context)
          text = ->(exception:, **) { I18n.t("treaty.inventory.evaluation_error", name: name.name, exception:) }

          Treaty::Boundary.call(text) do
            case source
            when Symbol then context.send(source)
            when Proc then context.instance_exec(&source)
            else source
            end
          end
        end

        private

        # Rejects an empty name and the names of public methods that {Executor::Inventory} has itself.
        def validate_name!(name)
          reject!("treaty.inventory.invalid_name", name: name.inspect) if name.empty?
          return unless Treaty::Action::Executor::Inventory.method_defined?(name)

          reject!("treaty.inventory.reserved_name", name: name.name)
        end

        # Raises {Exceptions::Definition} with the text under the key.
        def reject!(key, **details)
          raise Treaty::Exceptions::Definition, I18n.t(key, **details)
        end
      end
    end
  end
end
