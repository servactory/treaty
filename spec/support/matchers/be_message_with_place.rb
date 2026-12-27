# frozen_string_literal: true

# Passes for a text that is exactly this message, a comma and the place of an exception in this file, with its line
# and its method. An error has such a message if its `cause` is left out. The file is the usual `__FILE__` or a path
# from the root of the gem.
#
# @example
#   expect(error.message).to be_message_with_place("Service raised KeyError (key not found: :id)", __FILE__)
#   # Service raised KeyError (key not found: :id), /treaty/spec/execution/errors_spec.rb:7:in 'block in call'
RSpec::Matchers.define :be_message_with_place do |message, file|
  match do |text|
    start = "#{message}, #{File.expand_path(file, Treaty::Engine.root)}:"

    text.start_with?(start) && text.delete_prefix(start).match?(/\A\d+:in [^\n]+\z/)
  end
end
