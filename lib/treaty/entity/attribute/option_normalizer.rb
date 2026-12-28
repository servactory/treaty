# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      # Brings options to one form, a hash of the value and `message:`, so that the rest of the gem does not care how
      # the author wrote them. {Option::Base} describes both ways to write an option.
      #
      # A hash counts as the full form only if it has the value and no keys besides it and `message:`. Any other hash is
      # the value itself, which is what `default: { is: 1, other: 2 }` needs. In other options such a hash is a mistake,
      # {Tools::DeclarationRules} and the option itself report it.
      #
      # @example
      #   OptionNormalizer.normalize(required: true, in: { in: [10, 50], message: "Choose 10 or 50" })
      #   # => { required: { is: true, message: nil }, inclusion: { in: [10, 50], message: "Choose 10 or 50" } }
      #
      # @api private
      class OptionNormalizer
        SHORT_NAMES = { in: :inclusion }.freeze
        private_constant :SHORT_NAMES

        class << self
          # @param options [Hash{Symbol => Object}] as the author wrote them, unknown ones included
          # @return [Hash{Symbol => Hash}] under their full names, in the same order
          def normalize(options)
            options.to_h do |key, value|
              [option_name(key), full_form_of(value, value_key_of(key))]
            end
          end

          # @param key [Symbol]
          # @return [Symbol] the name in {Option::Registry}: `:inclusion` for `:in`
          def option_name(key)
            SHORT_NAMES.fetch(key, key)
          end

          # @param key [Symbol]
          # @return [Array<Symbol>, nil] the keys of the full form, `nil` if there is no such option
          def keys_of(key)
            [value_key_of(key), :message] if Option::Registry.registered?(option_name(key))
          end

          private

          # `:in` for `in:` and `inclusion:`, `:to` for `cast:`, and `:is` for all others, unknown ones included.
          def value_key_of(key)
            (Option::Registry.processor_for(option_name(key)) || Option::Base).value_key
          end

          # Both keys are always there: without `message:` it is `nil`.
          def full_form_of(value, value_key)
            return { value_key => value, message: nil } unless full_form?(value, value_key)

            { value_key => value.fetch(value_key), message: value.fetch(:message, nil) }
          end

          # With any key besides the value and `message:` the hash is a value itself.
          def full_form?(value, value_key)
            value.is_a?(Hash) && value.key?(value_key) && (value.keys - [value_key, :message]).empty?
          end
        end
      end
    end
  end
end
