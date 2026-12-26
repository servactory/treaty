# frozen_string_literal: true

# Passes if the block raises an error of a contract declaration with exactly this message.
#
# @example
#   expect { build_contract(request:) }.to raise_declaration_error("Nesting level 6 exceeds ...")
RSpec::Matchers.define :raise_declaration_error do |message|
  supports_block_expectations

  match do |block|
    block.call
    false
  rescue Treaty::Exceptions::Base => e
    @error = e
    [
      Treaty::Exceptions::NestedAttributes,
      Treaty::Exceptions::MethodName,
      Treaty::Exceptions::Inventory,
      Treaty::Exceptions::VersionMultipleDefaults,
      Treaty::Exceptions::VersionDefaultDeprecatedConflict
    ].include?(e.class) && e.message == message
  end

  failure_message do
    actual = @error ? "#{@error.class}: #{@error.message}" : "no error"

    "expected a declaration error with the message #{message.inspect}, got #{actual}"
  end
end
