# frozen_string_literal: true

module Treaty
  module Exceptions
    # Raised when a request names a version the contract does not have. Rails answers 404.
    #
    # The message shows what `config.version` read from the request. It has to be a number: `v2` is not found even in
    # a contract with version 2. If the contract has the version but it is switched off, it is {Deprecated}; if
    # the request names none, {SpecifiedVersionNotFound}.
    #
    # @example
    #   class Posts::IndexTreaty < ApplicationTreaty
    #     version 1 do
    #       # ...
    #     end
    #   end
    #
    #   Posts::IndexTreaty.call!(version: "3", params: {})
    #   # raises VersionNotFound: Version 3 not found in treaty definition
    class VersionNotFound < Rejection
    end
  end
end
