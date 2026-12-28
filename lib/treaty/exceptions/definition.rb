# frozen_string_literal: true

module Treaty
  module Exceptions
    # Raised when a contract is declared incorrectly. The author of the contract has to fix it: no request can.
    #
    # A mistake in an attribute or in a version is found when the class is loaded, and the first line of the backtrace
    # outside of the gem is the line of the attribute or of the version. An application that loads all classes at once,
    # as Rails does in production, does not start. A second argument of `treaty` that is not a contract is found when
    # the controller is loaded, and a wrong setting in {Configuration} when the application starts.
    #
    # What depends on data or on a lambda is found only on a request, and Rails answers 500:
    #
    # - a `default:` of an attribute does not match its block
    # - two attributes have one name in the result, and the conditions of both are met
    # - lambdas `default:` of several versions return `true`, or one returns neither `true` nor `false`
    # - the block of `deprecated` calls a method that does not exist
    # - the class that `delegate_to` names by a string or a symbol does not exist, or the service has no such method,
    #   see {Action::Versions::Factory#delegate_to}
    # - the class of the contract does not exist
    # - a `provide` in a controller is incorrect
    #
    # If the contract is correct and the code it calls fails, {Execution} is raised instead.
    #
    # @example
    #   class PostEntity < Treaty::Entity::Base
    #     object :author do
    #       string :name, cast: "integer"
    #     end
    #   end
    #   # raises Definition: Option 'cast' for attribute 'author.name' must be a Symbol. Got: String
    #
    #   class PostEntity < Treaty::Entity::Base
    #     object :author
    #   end
    #   # raises Definition: Attribute 'author' has no fields. Declare them in a block, or accept any hash with
    #   #   `object :author, type: Hash`
    #
    #   class Posts::DeleteTreaty < ApplicationTreaty
    #     version 1 do
    #       response 204
    #     end
    #   end
    #   # raises Definition: Executor is not defined for version 1
    class Definition < Base
    end
  end
end
