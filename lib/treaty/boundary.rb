# frozen_string_literal: true

module Treaty
  # Runs code of the application: a service, a source of `provide`, a lambda of a contract, `config.version`, a method
  # of a value that a check of the data calls.
  # Only exceptions of Treaty come out, and which one does not depend on how that code is written:
  #
  # - {Exceptions::Failure} for `Failure` of Servactory, with its text, and for the same exception raised by hand.
  #   Servactory raises it for `fail!`, for `fail_on!` and for any error inside `wrap_in` without `rollback`.
  #   A `NameError`, an exception of Treaty and the one of `success!` are treated as if Servactory had not wrapped them
  # - {Exceptions::Rejection} for an exception that has a status in Rails, such as `ActiveRecord::RecordNotFound`
  # - {Exceptions::Execution} for any other `StandardError` and for a request rejected by a nested contract:
  #   what the client sent to the outer contract was correct
  #
  # Once the service has answered, nothing is a refusal, and an {Exceptions::Execution} names the exception that
  # Servactory has wrapped, not its `Failure`.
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
      #   `error` is the text of the error as it is, in any encoding. Called only if the block fails. The text is used
      #   as it is: without `exception` the log may not show why the code failed, see {.append}.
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
        origin = ServactoryError.origin_of(error)
        error = origin unless refusal && refusal_if_wrapped?(origin)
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
        Rails.logger.error(line_for(error, ->(exception:, **) { append(text, exception) }))
        Rails.error.report(error, handled: true)
      end

      # Adds the exception to a text that does not name it: one that the client gets too or one from `message:`.
      #
      # @param text [String]
      # @param exception [String] what `message` of {.call} gets under this name
      # @return [String]
      def append(text, exception)
        text.end_with?(".", "!", "?", ":", "…") ? "#{text} #{exception}" : "#{text}. #{exception}"
      end

      private

      # Goes through every `cause`, as `rescue_from` does.
      def refusal_in_chain?(error)
        return false if error.nil?

        error.is_a?(Exceptions::Rejection) || ServactoryError.failure?(error) || status?(error) ||
          refusal_in_chain?(error.cause)
      end

      # Whether `Failure` of Servactory made of this exception is a refusal. A mistake in the code is not one, and
      # an exception of Treaty already says what to answer. The text of `success!` holds all values of the service.
      def refusal_if_wrapped?(origin)
        !(origin.is_a?(NameError) || origin.is_a?(Exceptions::Base) || ServactoryError.success?(origin))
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
        rejection = rejection_for(error, refuse)
        return if rejection.nil?

        # The answer does not name the exception, so it goes to the log. The text of `fail!` is the answer.
        origin = ServactoryError.origin_of(error)
        Rails.logger.info(line_for(origin, message)) unless ServactoryError.failure?(origin)
        raise rejection, cause: error
      end

      # `nil` for a breakdown. The text from `refuse` wins over the status of the exception, but not over `fail!`.
      def rejection_for(error, refuse)
        # An application could not render the text as JSON with broken bytes.
        return Exceptions::Failure.new(Text.utf8(error.message)) if ServactoryError.failure?(error)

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

      # The error and its causes: `RuntimeError (No post) <- KeyError (key not found: :id)`.
      def chain_of(error)
        exception = "#{Text.utf8(error.class)} (#{Text.utf8(error.message)})"

        error.cause.nil? || names_chain?(error) ? exception : "#{exception} <- #{chain_of(error.cause)}"
      end

      # Whether the message of the error already names its causes, as {.break!} writes it. A subclass comes only from
      # the application, so its message does not. An {Exceptions::Execution} that the application itself has raised
      # cannot be told apart, so it is shown without its causes.
      def names_chain?(error)
        error.instance_of?(Exceptions::Execution) || error.instance_of?(Exceptions::Definition)
      end

      # The text from `message` and, if the backtrace has one, the line that failed.
      def line_for(error, message)
        text = message.call(exception: chain_of(error), error: error.message)

        [text, place_of(error)].compact.join(", ")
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
