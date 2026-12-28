# frozen_string_literal: true

module Treaty
  module Action
    module Context
      # Lets a contract be called: {Callable} is for its class, {Workspace} for the instance that is created for every
      # call.
      #
      # @api private
      module DSL
        # @param base [Class]
        # @return [void]
        def self.included(base)
          base.extend(Callable)
          base.include(Workspace)
        end
      end
    end
  end
end
