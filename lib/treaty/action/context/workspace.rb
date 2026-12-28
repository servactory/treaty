# frozen_string_literal: true

module Treaty
  module Action
    module Context
      # The end of the chain of `call!`: {Versions::Workspace} calls `super` first to get the versions of the contract
      # and then does the work.
      #
      # @api private
      module Workspace
        private

        # Leads from {Callable#call!} to {#call!} of the instance, which {Versions::Workspace} redefines.
        def _call!(
          context:,
          inventory:,
          version:,
          params:,
          collection_of_versions:
        )
          call!(
            context:,
            inventory:,
            version:,
            params:,
            collection_of_versions:
          )
        end

        # Only keeps the versions: the steps of a call are in {Versions::Workspace#call!}.
        def call!(
          collection_of_versions:,
          **
        )
          @collection_of_versions = collection_of_versions
        end
      end
    end
  end
end
