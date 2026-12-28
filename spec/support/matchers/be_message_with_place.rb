# frozen_string_literal: true

# Passes for a text that is exactly this message, a comma and the place of an exception in this file, with its line
# and its method. An error has such a message if an exception of the application has led to it. The file is the usual
# `__FILE__`, a path from the root of the gem or a regular expression for a file of another gem.
#
# Ruby 3.3 writes "undefined method `title' for nil", so the message can have either quote.
#
# @example
#   text = "TestTreaty, version 1: Service raised KeyError (key not found: :id)"
#   expect(error.message).to be_message_with_place(text, __FILE__)
#   # TestTreaty, version 1: Service raised KeyError (key not found: :id),
#   #   /treaty/spec/treaty/action/versions/execution/request_errors_spec.rb:7:in 'Hash#fetch'
RSpec::Matchers.define :be_message_with_place do |message, file|
  match do |text|
    start = "#{message}, ".tr("`", "'")
    text = text.tr("`", "'")
    path = text.delete_prefix(start)[/\A(.+):\d+:in [^\n]+\z/, 1]

    text.start_with?(start) && !path.nil? &&
      values_match?(file.is_a?(Regexp) ? file : File.expand_path(file, Treaty::Engine.root), path)
  end
end
