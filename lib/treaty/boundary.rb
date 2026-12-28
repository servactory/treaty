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
  # The message of an {Exceptions::Execution} names the whole chain of `cause` and the line that failed, because
  # Rails 7.1 writes no `cause` to the log.
  #
  # `rescue_from` and error trackers look through the whole chain of `cause` and would take a breakdown for a refusal.
  # An {Exceptions::Execution} therefore has no `cause` if the chain holds a refusal, `fail!` of Servactory included, or
  # an exception with a status. It keeps the backtrace of the rescued exception instead.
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
        handle(e, message, refusal:, refuse:)
      end

      # Raises what {.call} raises when its block fails with this error. For code that has already rescued it.
      #
      # @param error [StandardError] the rescued exception
      # @param (see .call)
      # @return [void] never returns
      # @raise [Exceptions::Base] always
      def handle(error, message, refusal: true, refuse: nil)
        error = origin_of(error)
        raise error if passes?(error, refusal)

        reject_if_refusal!(error, message, refuse) if refusal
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

        # Without the `cause` the log of Rails shows no line of the stack: it reads `backtrace_locations`, which is
        # `nil` if `raise` gets the backtrace as strings, and Ruby 3.3 takes nothing else. So the text names the line.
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

      # Goes through every `cause`, as `rescue_from` does.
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

      # Whether Servactory is installed and this is the exception of its `fail!`.
      def servactory_failure?(error)
        defined?(::Servactory::Exceptions::Failure) && error.is_a?(::Servactory::Exceptions::Failure)
      end

      # Errors of Treaty go on as they are, except a rejection by a nested contract or after the service has answered.
      def passes?(error, refusal)
        return false unless error.is_a?(Exceptions::Base)

        error.is_a?(Exceptions::Rejection) ? refusal && !nested_rejection?(error) : true
      end

      # Whether a nested contract raised it. Subclasses do not count, {NESTED_REJECTIONS} says why.
      def nested_rejection?(error)
        NESTED_REJECTIONS.include?(error.class)
      end

      # Returns only if the error is a breakdown, a refusal is raised from here.
      def reject_if_refusal!(error, message, refuse)
        # An application could not render the text as JSON with broken bytes.
        raise Exceptions::Failure, Text.utf8(error.message), cause: error if servactory_failure?(error)

        rejection = rejection_for(error, refuse)
        return if rejection.nil?

        # The answer does not name the exception, so it goes to the log.
        Rails.logger&.info(line_for(error, message))
        raise rejection, cause: error
      end

      # `nil` for a breakdown, otherwise the text from `refuse` wins over the status of the exception.
      def rejection_for(error, refuse)
        status = status?(error) && !nested_rejection?(error)
        text = refuse&.call(error, status)
        return Exceptions::Validation.new(text) if text

        Exceptions::Rejection.new(rejection_text_for(error)) if status
      end

      # Whether Rails has a status for this very class: a subclass does not inherit it.
      def status?(error)
        ActionDispatch::ExceptionWrapper.rescue_responses.key?(error.class.name)
      end

      # Names only the status, such as `Not Found`: the client must not see the text of the exception.
      def rejection_text_for(error)
        status = ActionDispatch::ExceptionWrapper.status_code_for_exception(error.class.name)
        reason = Rack::Utils::HTTP_STATUS_CODES.fetch(status, status.to_s)

        I18n.t("treaty.execution.request_rejected", reason:)
      end

      # Adds the chain of exceptions at the end, unless the text already shows it. The usual text of an option does not:
      # the client gets the same one. A text in `message:` and a translation may leave it out too.
      def full_text_for(error, message)
        exception = chain_of(error)
        text = message.call(exception:, error: error.message)

        return text if text.include?(exception)

        text.end_with?(".", "!", "?", ":", "…") ? "#{text} #{exception}" : "#{text}. #{exception}"
      end

      # The error and its causes: `RuntimeError (No post) <- KeyError (key not found: :id)`.
      def chain_of(error)
        text = Text.utf8(error.message)
        exception = "#{Text.utf8(error.class)} (#{text})"
        return exception if error.cause.nil?

        rest = chain_of(error.cause)
        # The text of a nested {Exceptions::Execution} already names its own chain, but its class does not prove it:
        # an application can raise this class with any text. The class is left out of the comparison:
        # `RuntimeError (x)` raised from `RuntimeError (x)` is two errors.
        text.include?(rest) ? exception : "#{exception} <- #{rest}"
      end

      # The full text and, if the backtrace has one, the line that failed.
      def line_for(error, message)
        [full_text_for(error, message), place_of(error)].compact.join(", ")
      end

      # By default the cleaner of Rails knows only `app`, `config`, `lib` and `test`. For code elsewhere, such as
      # `packs`, the first line outside of Treaty is taken, which can be a line of a gem.
      def place_of(error)
        # The cleaner fails on a path with broken bytes or in another encoding.
        lines = lines_inside_call(error).map { |line| Text.utf8(line) }
        lines.select! { |line| Location.outside?(line) }

        Rails.backtrace_cleaner.clean(lines).first || lines.first
      end

      # The lines that the backtrace shares with the current stack led to the contract, not to the failure. One of them
      # can belong to the application: an `around_action` of the controller.
      def lines_inside_call(error)
        backtrace = error.backtrace.to_a
        shared = backtrace.reverse.zip(caller.reverse).take_while { |line, current| line == current }

        backtrace.first(backtrace.size - shared.size)
      end
    end
  end
end
