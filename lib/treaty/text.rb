# frozen_string_literal: true

module Treaty
  # Prepares text from outside of the gem to become a part of an error.
  #
  # Ruby raises `Encoding::CompatibilityError` when it joins two strings that have different encodings and both hold
  # more than ASCII: a text in UTF-8 and the body of an answer of `Net::HTTP`, which is binary. A text in UTF-16 or
  # UTF-32 cannot be joined even if it holds only ASCII.
  #
  # @api private
  module Text
    # A header and the body of an answer come as bytes without an encoding. Almost always they are UTF-8.
    BYTES = [Encoding::UTF_8, Encoding::BINARY, Encoding::US_ASCII].freeze
    private_constant :BYTES

    # @param value [Object]
    # @return [String] the text of the value in UTF-8, what cannot be read is replaced with `U+FFFD`
    #
    # @example
    #   Treaty::Text.utf8("10 \xE2\x82\xAC".b).encoding # => #<Encoding:UTF-8>
    def self.utf8(value)
      text = value.to_s
      # `def to_s = name` of an object returns `nil` for an empty name.
      text = text.to_s unless text.is_a?(String)
      return String.new(text, encoding: Encoding::UTF_8).scrub if BYTES.include?(text.encoding)

      text.encode(Encoding::UTF_8, invalid: :replace, undef: :replace)
    rescue Encoding::ConverterNotFoundError
      # Ruby knows some encodings, such as UTF-7, only by name.
      String.new(text, encoding: Encoding::UTF_8).scrub
    end
  end
end
