# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      # An attribute of an entity. It is required unless it is declared `:optional`, on both sides of a contract.
      #
      # @api private
      class Attribute < Base
        private

        # The rule for an attribute with neither `:required` nor `:optional`.
        def required_by_default?
          true
        end
      end
    end
  end
end
