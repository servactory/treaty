# frozen_string_literal: true

module Treaty
  module Action
    module Inventory
      # The block of `treaty` in a controller: lists the data that the service receives as `inventory:`.
      #
      # The block runs on every request, so a mistake in it is found on the first one. `self` in it is not
      # the controller: refer to a method of the controller by a symbol or call it in a lambda.
      #
      # @example
      #   treaty :index do
      #     provide :current_user
      #     provide :posts, from: :published_posts
      #     provide :host, from: -> { request.host }
      #     provide :limit, from: 10
      #   end
      class Factory
        # @return [Collection]
        attr_reader :collection

        # @param action_name [Symbol] the action, for texts of errors
        def initialize(action_name)
          @action_name = action_name
          @collection = Collection.new
        end

        # Gives the service a value under a name: `inventory.posts` for `provide :posts`. A method and a lambda are
        # called when the service reads the value for the first time, and not at all if it never does.
        #
        # The name of a public method that `inventory` itself has, such as `:method` or `:to_h`, is not allowed:
        # the service would call that method instead.
        #
        # @param name [Symbol]
        # @param from [Symbol, Proc, Object] a method of the controller, which may be private, a lambda that runs in
        #   the controller, or the value itself. `nil` is not allowed: use `-> {}` for it.
        # @return [void]
        # @raise [Exceptions::Definition] if the name is not a symbol, is reserved or taken, or if the source is `nil`
        #
        # @example
        #   provide :current_user
        #   provide :posts, from: -> { current_user.posts }
        def provide(name, from: name)
          reject!("treaty.inventory.name_must_be_symbol", name: name.inspect) unless name.is_a?(Symbol)

          item = Inventory.new(name:, source: from)
          reject!("treaty.inventory.already_declared", name: name.name, action: @action_name.to_s) if taken?(name)

          @collection << item
        end

        private

        # Whether the block has already provided something under this name.
        def taken?(name)
          @collection.names.include?(name)
        end

        # Raises {Exceptions::Definition} with the text under the key.
        def reject!(key, **details)
          raise Treaty::Exceptions::Definition, I18n.t(key, **details)
        end

        # Raises {Exceptions::Definition} for any name: the block takes only `provide`.
        def method_missing(name, *, &_block)
          reject!("treaty.inventory.unknown_method", method: name.name, action: @action_name.to_s)
        end

        # `false` for any name: {#method_missing} only raises an error.
        def respond_to_missing?(name, *)
          super
        end
      end
    end
  end
end
