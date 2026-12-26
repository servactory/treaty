# frozen_string_literal: true

module Treaty
  module Exceptions
    # Raised when a request names no version, or a blank one, and the contract has no default version.
    # Rails answers 400.
    #
    # Either the client names a version where `config.version` reads it, or the contract marks one version
    # with `default: true`. If the request names a version the contract does not have, it is {VersionNotFound}.
    #
    # @example
    #   class Posts::IndexTreaty < ApplicationTreaty
    #     version 1 do
    #       # ...
    #     end
    #   end
    #
    #   Posts::IndexTreaty.call!(version: nil, params: {})
    #   # raises SpecifiedVersionNotFound: Specified version is required for validation
    class SpecifiedVersionNotFound < Rejection
    end
  end
end
