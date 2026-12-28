# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      # The helpers `:required` and `:optional`, a short way to write the option `required:`.
      #
      # @api private
      class HelperMapper
        HELPER_MAPPINGS = {
          required: { required: true },
          optional: { required: false }
        }.freeze

        class << self
          # @param helpers [Array<Symbol>] only those that {.helper?} knows
          # @return [Hash{Symbol => Object}] the options they stand for: `{ required: true }` for `[:required]`
          def map(helpers)
            helpers.each_with_object({}) do |helper, result|
              result.merge!(HELPER_MAPPINGS.fetch(helper))
            end
          end

          # @param symbol [Object] what the author of a contract wrote after the name of an attribute
          # @return [Boolean]
          def helper?(symbol)
            HELPER_MAPPINGS.key?(symbol)
          end
        end
      end
    end
  end
end
