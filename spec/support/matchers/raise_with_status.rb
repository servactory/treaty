# frozen_string_literal: true

# Passes if the block raises an error of exactly this class with exactly this message, and Rails answers it with
# this status. `caused_by` checks the class and the message of `cause`, `without_cause` checks that there is none.
#
# @example
#   expect { contract.request({ title: 1 }) }
#     .to raise_with_status(Treaty::Exceptions::Validation, 422, "Attribute 'title' must be a String, got Integer")
#   expect { contract.request({ title: "Hello" }) }
#     .to raise_with_status(Treaty::Exceptions::Execution, 500, "Computed failed for attribute 'title'")
#     .caused_by(RuntimeError, "No connection")
RSpec::Matchers.define :raise_with_status do |exception, status, message|
  supports_block_expectations

  chain(:caused_by) { |cause, text| @cause = [cause, text] }
  chain(:without_cause) { @cause = [] }

  match do |block|
    block.call
    false
  rescue StandardError => e
    @facts = facts_about(e)
    @facts.first(3) == [exception, status, message] && (@cause.nil? || @facts.last == @cause)
  end

  failure_message do
    expected = [exception, status, message, *(@cause && [@cause])]

    "expected #{expected.inspect}, got #{@facts&.first(expected.size).inspect}"
  end

  def facts_about(error)
    status = ActionDispatch::ExceptionWrapper.new(Rails.backtrace_cleaner, error).status_code
    cause = error.cause

    [error.class, status, error.message, cause ? [cause.class, cause.message] : []]
  end
end
