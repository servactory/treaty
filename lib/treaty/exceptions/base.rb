# frozen_string_literal: true

module Treaty
  module Exceptions
    # Superclass of all errors Treaty defines. The class says who has to fix the problem: {Rejection} - the client,
    # {Definition} - the author of the contract, {Execution} - the author of the application code.
    class Base < StandardError
    end
  end
end
