# frozen_string_literal: true

module Treaty
  module Exceptions
    # Raised when a contract is declared incorrectly. The author of the contract has to fix it: no request can.
    # Rails answers 500 if the mistake is found while a request is served.
    #
    # If the contract is correct and the code it calls fails, {Execution} is raised instead.
    class Definition < Base
    end
  end
end
