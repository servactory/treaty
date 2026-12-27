# frozen_string_literal: true

# Passes if the block raises an error of exactly this class with exactly this message, and Rails answers it with
# this status. `caused_by` checks the class and the message of `cause`, `without_cause` checks that there is none.
# `raised_in` is for a message that ends with the place of the original exception, see `be_message_with_place`.
#
# @example
#   expect { contract.request({ title: 1 }) }
#     .to raise_with_status(Treaty::Exceptions::Validation, 422, "Attribute 'title' must be a String, got Integer")
#   expect { contract.request({ title: "Hello" }) }
#     .to raise_with_status(Treaty::Exceptions::Execution, 500, "Computed failed for attribute 'title'")
#     .caused_by(RuntimeError, "No connection")
#
#   expect { contract.respond({ id: "1" }) }
#     .to raise_with_status(Treaty::Exceptions::Execution, 500, "Service raised RecordNotFound (No post)")
#     .without_cause.raised_in(__FILE__)
RSpec::Matchers.define :raise_with_status do |exception, status, message|
  supports_block_expectations

  chain(:caused_by) { |cause, text| @cause = [cause, text] }
  chain(:without_cause) { @cause = [] }
  chain(:raised_in) { |file| @file = file }

  match do |block|
    block.call
    false
  rescue StandardError => e
    @facts = facts_about(e)
    values_match?([exception, status, expected_message(message)], @facts.first(3)) &&
      (@cause.nil? || @facts.last == @cause)
  end

  failure_message do
    expected = [exception, status, expected_message(message), *(@cause && [@cause])]

    "expected #{expected.inspect}, got #{@facts&.first(expected.size).inspect}"
  end

  def expected_message(message)
    @file ? be_message_with_place(message, @file) : message
  end

  def facts_about(error)
    status = ActionDispatch::ExceptionWrapper.new(Rails.backtrace_cleaner, error).status_code
    cause = error.cause

    [error.class, status, error.message, cause ? [cause.class, cause.message] : []]
  end
end
