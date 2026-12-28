# frozen_string_literal: true

# Names the errors that many specs expect. Both are a `raise_with_status` and take its `caused_by`, `without_cause` and
# `raised_in`.
module ErrorMatchers
  # Passes if the block raises an error that the author of a contract has to fix, with exactly this message.
  #
  # @example
  #   expect { build_contract(request: proc { string "title" }) }
  #     .to raise_definition('Attribute name must be a Symbol, got String: "title"')
  #
  # @param message [String]
  # @return [RSpec::Matchers::DSL::Matcher]
  def raise_definition(message)
    raise_with_status(Treaty::Exceptions::Definition, 500, message)
  end

  # Passes if a method of a value fails while a contract of `build_contract` checks the data.
  #
  # @example
  #   age = Class.new { def ==(_other) = raise("No age") }.new
  #   contract = build_contract(response: proc { string :age, cast: :integer })
  #
  #   expect { contract.respond({ age: }) }
  #     .to raise_breakdown("RuntimeError (No age)").caused_by(RuntimeError, "No age").raised_in(__FILE__)
  #
  # @param error [String] the class and the message of the exception, as the text of the error shows them
  # @return [RSpec::Matchers::DSL::Matcher]
  def raise_breakdown(error)
    raise_with_status(
      Treaty::Exceptions::Execution, 500, "TestTreaty, version 1: Checking the data raised #{error}"
    )
  end
end

RSpec.configure do |config|
  config.include ErrorMatchers
end
