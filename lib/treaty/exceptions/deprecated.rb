# frozen_string_literal: true

module Treaty
  module Exceptions
    # Raised when a request names a version that the contract marks as `deprecated`, or names none and the default one
    # is deprecated at this moment. The service is not called. Rails answers 410: the client has to move to another
    # version.
    #
    # `deprecated` switches a version off. A version that still works must not have it.
    #
    # @example
    #   class Posts::IndexTreaty < ApplicationTreaty
    #     version 1 do
    #       deprecated true
    #       # ...
    #     end
    #   end
    #
    #   Posts::IndexTreaty.call!(version: "1", params: {})
    #   # raises Deprecated: Version 1 is deprecated and cannot be used
    class Deprecated < Rejection
    end
  end
end
