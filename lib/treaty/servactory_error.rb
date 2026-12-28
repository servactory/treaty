# frozen_string_literal: true

module Treaty
  # Recognizes the exceptions of Servactory by their classes. An application may not have Servactory installed.
  #
  # @api private
  module ServactoryError
    # @param error [Exception]
    # @return [Boolean, nil] whether `fail!` raised it, or Servactory itself in place of another exception
    def self.failure?(error)
      defined?(::Servactory::Exceptions::Failure) && error.is_a?(::Servactory::Exceptions::Failure)
    end

    # A `success_class` of the application is recognized only if it inherits from `Success` of Servactory.
    #
    # @param error [Exception]
    # @return [Boolean, nil] whether `success!` raised it
    def self.success?(error)
      defined?(::Servactory::Exceptions::Success) && error.is_a?(::Servactory::Exceptions::Success)
    end

    # @param error [Exception]
    # @return [Exception] what Servactory wrapped, several times if services call each other, otherwise the error itself
    def self.origin_of(error)
      original = error.meta[:original_exception] if failure?(error) && error.meta.is_a?(Hash)

      original.is_a?(StandardError) ? origin_of(original) : error
    end
  end
end
