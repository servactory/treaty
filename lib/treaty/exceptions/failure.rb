# frozen_string_literal: true

module Treaty
  module Exceptions
    # Raised when the service itself refuses a valid request: the item is sold out, the period is closed.
    # Rails answers 422. {Rejection} shows how to send the message to the client.
    #
    # Raise it from the code a contract runs. `Failure` of a Servactory service becomes this one with the same text:
    # from `fail!`, `fail_on!` or any error inside `wrap_in` without `rollback`. Only a `NameError`, answered
    # with 500, and an exception of Treaty are treated as if Servactory had not wrapped them.
    #
    # Rails looks up a status by the exact name of a class. Add a subclass to
    # `config.action_dispatch.rescue_responses`, otherwise it is answered with 500.
    #
    # @example
    #   raise Treaty::Exceptions::Failure, "The post is already published"
    #
    # @example A subclass with its own status
    #   class Conflict < Treaty::Exceptions::Failure; end
    #
    #   # config/application.rb
    #   config.action_dispatch.rescue_responses["Conflict"] = :conflict
    class Failure < Rejection
    end
  end
end
