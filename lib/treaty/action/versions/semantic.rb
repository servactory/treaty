# frozen_string_literal: true

module Treaty
  module Action
    module Versions
      # The number of a version. It is compared as a number, not as text: `1`, `1.0` and `"1.0.0"` are the same version,
      # and `"1.0.0.rc1"` comes before all of them.
      #
      # `Gem::Version` remembers every string it has been created from, and strings that clients send would stay in
      # the memory forever. It does not do so for a subclass.
      #
      # @api private
      class Semantic < Gem::Version
        # @param value [Object] what the application read from a request
        # @return [Semantic, nil] `nil` if the value is blank or is not a number of a version
        def self.parse(value)
          text = value.is_a?(Array) ? value.join(".") : value.to_s
          # A regular expression fails on bytes that are not valid in the encoding of the string.
          text = text.scrub

          # `Gem::Version` takes a blank string for 0.
          new(text) if !text.strip.empty? && correct?(text)
        end

        # @param value [Integer, Float, String, Array] what the author of a contract wrote after `version`
        # @return [Semantic]
        # @raise [Exceptions::Definition] if it is not a number of a version
        def self.parse!(value)
          parse(value) || raise(
            Treaty::Exceptions::Definition,
            I18n.t("treaty.versioning.factory.invalid_version", type: value.class.to_s, value: value.inspect)
          )
        end
      end
    end
  end
end
