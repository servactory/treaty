# frozen_string_literal: true

module Treaty
  module Exceptions
    # Raised when a contract is declared incorrectly. The author of the contract has to fix it: no request can.
    #
    # A mistake in an attribute is found when the class is loaded, and the first line of the backtrace outside of
    # the gem is the line of the attribute. An application that loads all classes at once, as Rails does in production,
    # does not start. Two mistakes depend on the data and are found on a request: a `default:` that does not match
    # its block, and two attributes with one name in the result if the conditions of both are met.
    # Rails answers 500 if the mistake is found while a request is served.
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
    class Definition < Base
    end
  end
end
