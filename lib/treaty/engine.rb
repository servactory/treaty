# frozen_string_literal: true

module Treaty
  # Connects Treaty to Rails: the settings, the statuses of rejected requests and `treaty` in controllers.
  class Engine < ::Rails::Engine
    isolate_namespace Treaty

    config.treaty = Treaty::Configuration.new

    # Numbers, because Rack renamed the symbol of 422.
    config.action_dispatch.rescue_responses.merge!(
      "Treaty::Exceptions::Rejection" => 422,
      "Treaty::Exceptions::Validation" => 422,
      "Treaty::Exceptions::Failure" => 422,
      "Treaty::Exceptions::SpecifiedVersionNotFound" => 400,
      "Treaty::Exceptions::VersionNotFound" => 404,
      "Treaty::Exceptions::Deprecated" => 410
    )

    # Changes the settings of Treaty. Call it in an initializer of the application.
    #
    # @yieldparam config [Configuration]
    # @return [void]
    #
    # @example
    #   Treaty::Engine.configure do |config|
    #     config.version = ->(controller) { controller.request.headers["X-Api-Version"] }
    #   end
    def self.configure
      yield(config.treaty) if block_given?
    end

    initializer "treaty.exceptions" do
      # Rails takes the status of a wrapper from its `cause`. `+=` leaves the list of Rails itself untouched.
      ActionDispatch::ExceptionWrapper.wrapper_exceptions += ["Treaty::Exceptions::Rejection"]
    end

    initializer "treaty.validate_configuration" do
      # `after_initialize` alone is too late if the application loads all classes at once: a contract would already
      # have used a wrong setting.
      config.before_eager_load { config.treaty.validate! }
      config.after_initialize { config.treaty.validate! }
    end

    initializer "treaty.controller_methods" do
      ActiveSupport.on_load(:action_controller_base) do
        include Treaty::Controller::DSL
      end

      ActiveSupport.on_load(:action_controller_api) do
        include Treaty::Controller::DSL
      end
    end
  end
end
