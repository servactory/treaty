# frozen_string_literal: true

module Treaty
  module Exceptions
    # Raised when the code of the application that a contract calls fails or returns a wrong result: the service,
    # a source of `provide`, a lambda of the contract, `config.version`. The client has sent a correct request and
    # cannot fix it.
    #
    # The message names the place in the contract, and the reason is one of these:
    #
    # - the code failed: `Service raised KeyError (key not found: :id)`, `Inventory item 'posts' raised KeyError (...)`
    # - a method of an object that the service or a lambda returned failed while Treaty was checking it, such as `==`
    #   or `to_s`: `Checking the data raised KeyError (...)`
    # - the service returned what the `response` block does not accept
    # - `computed:` in a request returned a value that the block, `transform:` or `cast:` of its attribute does not
    #   accept
    # - the service read a name from `inventory` that the controller does not provide
    #
    # If an exception has led to the error, the message names it with its text and then everything in its chain of
    # `cause`, from the last one raised to the first. After them stands the line where the last one was raised, a line
    # of the application if there is one: `Service raised SyncError (closed) <- ActiveRecord::RecordNotFound
    # (No calendar), app/services/sync.rb:7:in 'Sync.call'`. There is no line if only Treaty and Ruby itself were
    # running, as for `"ten"` with `cast: :integer`. What the text of an exception already shows is not repeated: the
    # text of an {Execution} of a nested contract names its own chain.
    #
    # The exception itself is in `cause`. `rescue_from` looks through the chain of `cause` as well, so there is no
    # `cause` if the chain holds a {Rejection}, `fail!` of Servactory or an exception with a status in Rails, such as
    # `ActiveRecord::RecordNotFound` raised while the response is being read. The backtrace is then the original one.
    # If no exception has led to the error, there is no `cause` either, even when the contract is called inside
    # a `rescue` or the service reads a missing name from `inventory` inside its own.
    #
    # Do not rescue it: Rails answers 500 without the message, logs it and reports it to `Rails.error`. To refuse
    # a request from a service, raise {Failure}. A service that does not exist is another error, see
    # {Action::Versions::Factory#delegate_to}.
    #
    # @example
    #   class Posts::CreateTreaty < ApplicationTreaty
    #     version 2 do
    #       response(201) { string :id }
    #       delegate_to ->(params:) { params.fetch(:id) }
    #     end
    #   end
    #   # raises Execution: Posts::CreateTreaty, version 2: Service raised KeyError (key not found: :id),
    #   #   app/treaties/posts/create_treaty.rb:4:in 'Hash#fetch'
    #
    #   delegate_to ->(**) { "1" }
    #   # raises Execution: Posts::CreateTreaty, version 2: Service must return a Hash or an object with fields,
    #   #   got String
    #
    #   delegate_to ->(**) { { id: 1 } }
    #   # raises Execution: Posts::CreateTreaty, version 2, response: Attribute 'id' must be a String, got Integer
    class Execution < Base
    end
  end
end
