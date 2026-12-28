# frozen_string_literal: true

module Treaty
  module Action
    module Context
      # Gives a contract the method {#call!}.
      module Callable
        # Runs one version of the contract: checks `params`, calls the service once and checks what it returned.
        #
        # The action that `treaty` defines in a controller does it for every request. Call it yourself in a test of
        # a contract or outside of a controller.
        #
        # @param version [String, Numeric, Gem::Version, nil] `nil` and a blank string mean the default version
        # @param params [Hash, ActionController::Parameters, nil] with strings or symbols for keys. The lambdas of
        #   `computed:`, `if:` and `unless:` get a nested hash as it is, so `->(post:) { post[:title] }` does not find
        #   `"title"`. The params of a controller answer to both. The service, a lambda in `delegate_to` too, gets
        #   declared attributes under symbols on every level.
        # @param context [Object, nil] the object whose methods `provide` names, usually a controller
        # @param inventory [Inventory::Collection, nil] the data for `inventory:` of the service, see the second example
        # @return [Result]
        # @raise [Exceptions::Rejection] if the request is rejected: {Exceptions::Validation} for `params`,
        #   {Exceptions::SpecifiedVersionNotFound}, {Exceptions::VersionNotFound} and {Exceptions::Deprecated} for
        #   the version, {Exceptions::Failure} and `Rejection` itself for a refusal of the service
        # @raise [Exceptions::Execution] if the code of the application fails or the service returns a wrong result
        # @raise [Exceptions::Definition] if a mistake in the contract shows only on a request
        #
        # @example
        #   result = Posts::CreateTreaty.call!(version: "1", params: { post: { title: "Hello" } })
        #
        #   result.status # => 201
        #   result.data   # => { post: { id: "1", title: "Hello" } }
        #
        # @example With data that a controller provides
        #   factory = Treaty::Action::Inventory::Factory.new(:index)
        #   factory.provide :current_user, from: User.new(name: "Ann")
        #
        #   Posts::IndexTreaty.call!(version: "1", params: {}, inventory: factory.collection)
        def call!(version:, params:, context: nil, inventory: nil)
          treaty_instance = send(:new)

          _call!(treaty_instance, context:, inventory:, version:, params:)
        end

        private

        # Hands the instance the versions, which are declared in the class of the contract.
        def _call!(treaty_instance, context:, inventory:, version:, params:)
          treaty_instance.send(
            :_call!,
            context:,
            inventory:,
            version:,
            params:,
            collection_of_versions:
          )
        end
      end
    end
  end
end
