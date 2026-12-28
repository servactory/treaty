# frozen_string_literal: true

# Passes if the block raises an error of exactly this class with exactly this message, and Rails answers it with
# this status. `caused_by` checks the class and the message of `cause`, `without_cause` checks that there is none.
# `raised_in` is for a message that ends with the place of the original exception, see `be_message_with_place`.
#
# @example
#   contract = build_contract(request: proc { string :title, computed: -> { raise "No connection" } })
#   expect { contract.request({ title: "Hello" }) }
#     .to raise_with_status(
#       Treaty::Exceptions::Execution, 500, "Computed failed for attribute 'title'. RuntimeError (No connection)"
#     ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
#
#   treaty = define_treaty_with_executor(->(**) { raise Treaty::Exceptions::Failure, "Sold out" })
#   expect { treaty.call!(version: "1", params: {}) }
#     .to raise_with_status(Treaty::Exceptions::Failure, 422, "Sold out").without_cause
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
