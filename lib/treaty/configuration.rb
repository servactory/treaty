# frozen_string_literal: true

module Treaty
  # The settings of Treaty. An application changes them in an initializer with {Engine.configure}, and without one
  # the defaults work.
  #
  # @example config/initializers/treaty.rb
  #   Treaty::Engine.configure do |config|
  #     config.version = ->(controller) { controller.request.headers["X-Api-Version"] }
  #     config.attribute_nesting_level = 7
  #   end
  class Configuration
    # Reads the version of a contract from a request: a lambda or any object with the method `call`, which gets
    # the controller. If it returns `nil` or a blank string, the request gets the default version.
    #
    # An exception in it becomes {Exceptions::Rejection} if it has a status in Rails, otherwise
    # {Exceptions::Execution}.
    #
    # @return [#call, nil] `nil`, the initial value, gives every request the default version
    attr_accessor :version

    # How many objects and arrays an attribute can be nested in. `object :_self` counts too, although it adds no level
    # to the data. A contract that goes deeper is not loaded.
    #
    # @return [Integer] 5 initially
    attr_accessor :attribute_nesting_level

    # Starts with the defaults. Treaty reads only the object that {Engine} creates, a new one changes nothing.
    def initialize
      @version = nil
      @attribute_nesting_level = 5
    end

    # Called by {Engine} once the initializers have run. A setter cannot check its value: Rails has not loaded
    # the texts of errors by then.
    #
    # @api private
    # @return [void]
    # @raise [Exceptions::Definition] if a setting has a wrong value
    def validate!
      unless version.nil? || version.respond_to?(:call)
        reject!("treaty.configuration.invalid_version", type: version.class.to_s)
      end

      return if attribute_nesting_level.is_a?(Integer) && attribute_nesting_level.positive?

      reject!("treaty.configuration.invalid_attribute_nesting_level", value: attribute_nesting_level.inspect)
    end

    private

    # Raises {Exceptions::Definition} with the text under the key.
    def reject!(key, **details)
      raise Treaty::Exceptions::Definition, I18n.t(key, **details)
    end
  end
end
