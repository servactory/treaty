# frozen_string_literal: true

module Treaty
  module Action
    module Request
      module Attribute
        # An attribute of a `request` block. It is required unless it is declared `:optional`.
        #
        # @api private
        class Attribute < Treaty::Entity::Attribute::Base
          private

          def required_by_default?
            true
          end
        end
      end
    end
  end
end
