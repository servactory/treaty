# frozen_string_literal: true

# Passes if the contract calls its service and rejects the data that the service returns.
#
# `naming` and `with_message` work as in `reject_request`. The message starts with the contract and its version, so
# compare a part of it.
#
# @example
#   expect(contract).to reject_response({ id: nil }).naming(:id)
#   expect(contract).to reject_response({ id: nil }).with_message(a_string_including("Own text"))
RSpec::Matchers.define :reject_response do |data|
  chain(:naming) { |attribute| @message = a_string_including("'#{attribute}'") }
  chain(:with_message) { |message| @message = message }

  match do |contract|
    @result = contract.respond(data)
    false
  rescue Treaty::Exceptions::Execution => e
    @error = e
    contract.called? && (@message.nil? || values_match?(@message, e.message))
  end

  failure_message do |contract|
    if @error.nil?
      "expected the response #{data.inspect} to be rejected, but the client got #{@result.inspect}"
    elsif !contract.called?
      "expected the service to be called, but the request was rejected: #{@error.message}"
    else
      "expected the message to match #{description_of(@message)}, got #{@error.message.inspect}"
    end
  end
end
