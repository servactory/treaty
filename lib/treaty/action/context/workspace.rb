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
