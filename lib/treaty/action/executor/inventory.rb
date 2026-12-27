# frozen_string_literal: true

module Treaty
  module Action
    module Executor
      # What the service receives as `inventory:`: the data that the controller lists with `provide`, see
      # {Action::Inventory::Factory#provide}. Every name is a method, which ignores its arguments. A name that
      # the controller does not provide raises {Exceptions::Execution}, whose text lists those that it does.
      #
      # A value is taken from the controller when it is read for the first time and then kept, `nil` and `false` too.
      # `inspect` shows only the names, so the data do not get into logs.
      #
      # @example
      #   class Posts::IndexService
      #     def self.call(params:, inventory:)
      #       { posts: inventory.current_user.posts.first(params[:limit]) }
      #     end
      #   end
      #
      # @example An input of a Servactory service
      #   input :inventory, type: Treaty::Action::Executor::Inventory
      class Inventory
        # @param inventory [Action::Inventory::Collection, nil]
        # @param context [Object, nil] the controller
        def initialize(inventory, context)
          @inventory = inventory || Treaty::Action::Inventory::Collection.new
          @context = context
          @values = {}
        end

        # Reads all values.
        #
        # @return [Hash{Symbol => Object}]
        # @raise [Exceptions::Rejection] if a source refuses, or if it fails with an exception that has a status in
        #   Rails
        # @raise [Exceptions::Execution] if a source fails otherwise
        def to_h
          @inventory.to_h { |item| [item.name, value_of(item)] }
        end

        # @return [String]
        def inspect
          "#<Treaty::Action::Executor::Inventory items=#{@inventory.names.inspect}>"
        end

        private

        # Accepts the names that the controller provides, any other one raises {Exceptions::Execution}.
        def method_missing(name, *)
          value_of(find_item(name))
        end

        # `true` only for the names that the controller provides.
        def respond_to_missing?(name, include_private = false)
          @inventory.names.include?(name) || super
        end

        # Asks the source only once, also if it gives `nil` or `false`.
        def value_of(item)
          @values.fetch(item.name) { @values[item.name] = item.evaluate(@context) }
        end

        # Never returns `nil`: a name that is not provided is an error.
        def find_item(name)
          @inventory.find { |item| item.name == name } || raise_item_not_found!(name)
        end

        # The text lists the names that the controller does provide.
        def raise_item_not_found!(name)
          Treaty::Boundary.break! do
            I18n.t(
              "treaty.executor.inventory.item_not_found",
              name: name.name,
              available: @inventory.names.join(", ")
            )
          end
        end
      end
    end
  end
end
