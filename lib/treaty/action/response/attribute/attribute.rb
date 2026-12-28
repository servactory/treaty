# frozen_string_literal: true

module Treaty
  module Action
    module Response
      module Attribute
        # An attribute of a `response` block. It is optional unless it is declared `:required`.
        #
        # @api private
        class Attribute < Treaty::Entity::Attribute::Base
          private

          # The rule for an attribute with neither `:required` nor `:optional`.
          def required_by_default?
            false
          end
        end
      end
    end
  end
end
