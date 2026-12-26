# frozen_string_literal: true

# Passes if the contract rejects these params and its service is not called.
#
# `naming` checks that the message names the attribute. Use it for attributes in the root: the message shows
# the others differently. `with_message` takes a string to compare the whole message or a matcher.
#
# @example
#   expect(contract).to reject_request({ title: 1 }).naming(:title)
#   expect(contract).to reject_request({ title: "" }).with_message("Enter a title")
RSpec::Matchers.define :reject_request do |params|
  chain(:naming) { |attribute| @message = a_string_including("'#{attribute}'") }
  chain(:with_message) { |message| @message = message }

  match do |contract|
    @received = contract.request(params)
    false
  rescue Treaty::Exceptions::Validation => e
    @error = e
    !contract.called? && (@message.nil? || values_match?(@message, e.message))
  end

  failure_message do |contract|
    if @error.nil?
      "expected the request #{params.inspect} to be rejected, but the service received #{@received.inspect}"
    elsif contract.called?
      "expected the service not to be called, but it received #{contract.calls.last.inspect}"
    else
      "expected the message to match #{description_of(@message)}, got #{@error.message.inspect}"
    end
  end
end
