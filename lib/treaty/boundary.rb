# frozen_string_literal: true

module Treaty
  # Runs code of the application: a service, a source of `provide`, a lambda of a contract, `config.version`, a method
  # of a value that a check of the data calls.
  # Only exceptions of Treaty come out, and which one does not depend on how that code is written:
  #
  # - {Exceptions::Failure} for `fail!` of Servactory and for the same exception raised by hand
  # - {Exceptions::Rejection} for an exception that has a status in Rails, such as `ActiveRecord::RecordNotFound`
  # - {Exceptions::Execution} for any other `StandardError` and for a request rejected by a nested contract:
  #   what the client sent to the outer contract was correct
  #
  # The message of an {Exceptions::Execution} names the rescued exception and everything in its chain of `cause`, each
  # with its text, and ends with the place where the application failed. Rails 7.1 writes no `cause` to the log.
  # What the text of an exception already shows, as that of a nested {Exceptions::Execution} does, is not repeated.
  #
  # `rescue_from` and error trackers look through the whole chain of `cause`. An {Exceptions::Execution} therefore
  # has no `cause` if the chain holds a refusal, `fail!` of Servactory included, or an exception with a status:
  # a breakdown would be handled as a refusal. It keeps the backtrace of the rescued exception instead. Only {.break!}
  # knows this rule.
  #
  # Exceptions other than `StandardError` pass through.
  #
  # @api private
  module Boundary
    # What a nested contract raises when it does not accept the data or the version it was called with. Its caller
    # passed them, so the client of the outer contract is not to blame.
    #
    # {Exceptions::Rejection} and {Exceptions::Failure} also come out of a nested contract, but they are left out on
    # purpose: there code of the application has refused, and the outer request is refused too. Classes are compared
    # exactly for the same reason: only the application raises subclasses of these.
    NESTED_REJECTIONS = [
      Exceptions::Validation,
      Exceptions::SpecifiedVersionNotFound,
      Exceptions::VersionNotFound,
      Exceptions::Deprecated
    ].freeze
    private_constant :NESTED_REJECTIONS

    class << self
      # Runs the block and returns its result.
      #
      # @param message [Proc] `->(exception:, error:)` returns the text of {Exceptions::Execution} and of the line
      #   in the log about a refusal. `exception` is the whole chain with its texts: `KeyError (key not found: :id)`.
      #   A text that does not show it gets it at the end. `error` is the text of the error as it is, in any encoding.
      #   Called only if the block fails.
      # @param refusal [Boolean] `false` once the service has answered: the client cannot fix anything any more,
      #   so every rejection becomes {Exceptions::Execution}
      # @param refuse [Proc, nil] `->(error, status)` returns the text of {Exceptions::Validation} if the client has
      #   to fix this exception, otherwise `nil`. `status` tells whether the exception has a status in Rails.
      # @yield the code of the application
      # @return [Object]
      # @raise [Exceptions::Base]
      def call(message, refusal: true, refuse: nil)
        yield
      rescue StandardError => e
        error = origin_of(e)
        raise error if passes?(error, refusal)

        reject!(error, message, refuse) if refusal
        break!(error, &message)
      end

      # Raises a breakdown, an error that the client cannot fix. Ruby would take `cause` from any `rescue` around
      # the call of the contract, so it is always given here.
      #
      # @param error [Exception, nil] the rescued exception, `nil` if Treaty itself has found the mistake
      # @param as [Class] {Exceptions::Execution} or {Exceptions::Definition}
      # @yield returns the text. With an error it is the same as `message` of {.call}, and the place comes last.
      # @return [void] never returns
      # @raise [Exceptions::Base] always
      def break!(error = nil, as: Exceptions::Execution, &message)
        raise as, yield, cause: nil if error.nil?

        # The log of Rails has no other place for an error without a `cause`: it shows lines only from
        # `backtrace_locations`, which are empty if `raise` gets the backtrace as strings. Ruby 3.3 takes nothing else.
        text = line_for(error, message)
        raise as, text, error.backtrace, cause: nil if refusal_in_chain?(error)

        raise as, text, cause: error
      end

      # Records an error that does not change the answer, such as a failed `message:`.
      #
      # @param text [String] what failed
      # @param error [Exception]
      # @return [void]
      def report(text, error)
        Rails.logger&.error(line_for(error, ->(**) { text }))
        Rails.error.report(error, handled: true)
      end

      private

      def refusal_in_chain?(error)
        return false if error.nil?

        error.is_a?(Exceptions::Rejection) || servactory_failure?(error) || status?(error) ||
          refusal_in_chain?(error.cause)
      end

      # Servactory turns any exception inside `wrap_in`, any exception listed in `fail_on!` and a misspelled output
      # into `fail!`. It is a refusal only if the author of the service gave it a text.
      def origin_of(error)
        return error unless servactory_failure?(error) && error.meta.is_a?(Hash)

        original = error.meta[:original_exception]
        return error unless original.is_a?(StandardError)

        original.is_a?(NameError) || original.message == error.message ? origin_of(original) : error
      end

      def servactory_failure?(error)
        defined?(::Servactory::Exceptions::Failure) && error.is_a?(::Servactory::Exceptions::Failure)
      end

      def passes?(error, refusal)
        return false unless error.is_a?(Exceptions::Base)

        error.is_a?(Exceptions::Rejection) ? refusal && !nested_rejection?(error) : true
      end

      def nested_rejection?(error)
        NESTED_REJECTIONS.include?(error.class)
      end

      def reject!(error, message, refuse)
        # An application could not render the text as JSON with broken bytes.
        raise Exceptions::Failure, Text.utf8(error.message), cause: error if servactory_failure?(error)

        rejection = rejection_for(error, refuse)
        return if rejection.nil?

        # The answer does not name the exception, so it goes to the log.
        Rails.logger&.info(line_for(error, message))
        raise rejection, cause: error
      end

      def rejection_for(error, refuse)
        status = status?(error) && !nested_rejection?(error)
        text = refuse&.call(error, status)
        return Exceptions::Validation.new(text) if text

        Exceptions::Rejection.new(rejection_text_for(error)) if status
      end

      def status?(error)
        ActionDispatch::ExceptionWrapper.rescue_responses.key?(error.class.name)
      end

      def rejection_text_for(error)
        status = ActionDispatch::ExceptionWrapper.status_code_for_exception(error.class.name)

        I18n.t(
          "treaty.execution.request_rejected",
          reason: Rack::Utils::HTTP_STATUS_CODES.fetch(status, status.to_s)
        )
      end

      def full_text_for(error, message)
        exception = chain_of(error)
        text = message.call(exception:, error: error.message)

        return text if text.include?(exception)

        text.end_with?(".", "!", "?") ? "#{text} #{exception}" : "#{text}. #{exception}"
      end

      def chain_of(error)
        text = Text.utf8(error.message)
        exception = "#{Text.utf8(error.class)} (#{text})"
        return exception if error.cause.nil?

        rest = chain_of(error.cause)
        # The class is left out of the comparison: `RuntimeError (x)` raised from `RuntimeError (x)` is two errors.
        text.include?(rest) ? exception : "#{exception} <- #{rest}"
      end

      def line_for(error, message)
        [full_text_for(error, message), place_of(error)].compact.join(", ")
      end

      # The first line of the application. If the cleaner knows none, as for code outside `app`, the first line outside
      # of Treaty. There is none if only Treaty and Ruby itself were running, as for `"ten"` with `cast: :integer`.
      def place_of(error)
        # The cleaner fails on a path with broken bytes or in another encoding.
        lines = lines_inside_call(error).map { |line| Text.utf8(line) }
        lines.select! { |line| Location.outside?(line) }

        Rails.backtrace_cleaner.clean(lines).first || lines.first
      end

      # The lines that the backtrace shares with the current stack led to the contract, not to the failure. One of them
      # can belong to the application: an `around_action` of the controller. Nothing is shared if the exception comes
      # from another thread or its backtrace is set by hand.
      def lines_inside_call(error)
        backtrace = error.backtrace.to_a
        shared = backtrace.reverse.zip(caller.reverse).take_while { |line, current| line == current }

        backtrace.first(backtrace.size - shared.size)
      end
    end
  end
end
