# frozen_string_literal: true

module Treaty
  module Exceptions
    # Raised when a request is rejected: the client has to change it. The message is safe to show.
    #
    # {Validation}, {SpecifiedVersionNotFound}, {VersionNotFound}, {Deprecated} and {Failure} tell the reasons apart.
    # `Rejection` itself stands for an exception of the application that has a status in Rails, such as
    # `ActiveRecord::RecordNotFound`. The original exception is in `cause`, and Rails takes the status from it,
    # so a `Rejection` without a `cause` is answered with 500. To reject a request yourself, raise {Failure}.
    #
    # Any status in `config.action_dispatch.rescue_responses` turns an exception into a `Rejection`, 5xx too. If
    # an application gives its `Overloaded` the status 503, the handler below answers 503, and the exception gets to
    # the log with the level `info` but not to `Rails.error`.
    #
    # Without a handler the status is still correct, but the client does not see the reason. Do not rescue
    # {Definition} and {Execution}: Rails answers 500, logs them and reports them to `Rails.error`.
    #
    # @example
    #   class ApplicationController < ActionController::API
    #     rescue_from Treaty::Exceptions::Rejection do |error|
    #       render json: { error: { message: error.message } }, status: error.status
    #     end
    #   end
    #
    #   # POST /posts with the body {}
    #   # => 422 {"error":{"message":"Attribute 'post' is required but was not provided or is empty"}}
    class Rejection < Base
      # The status Rails answers this exception with. An application changes it in
      # `config.action_dispatch.rescue_responses`.
      #
      # @return [Integer]
      def status
        # `ExceptionWrapper.new(nil, self).status_code` needs ActionView, which an initializer runs without.
        rails = ActionDispatch::ExceptionWrapper
        reported = rails.wrapper_exceptions.include?(self.class.name) ? cause : self

        rails.status_code_for_exception(reported.class.name)
      end
    end
  end
end
