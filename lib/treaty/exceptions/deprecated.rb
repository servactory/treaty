# frozen_string_literal: true

module Treaty
  module Exceptions
    # Raised when a request names a version that {Action::Versions::Factory#deprecated} switches off, or names none and
    # the default one is switched off at this moment. The service is not called. Rails answers 410: the client has to
    # move to another version.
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
