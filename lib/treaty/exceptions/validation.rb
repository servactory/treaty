# frozen_string_literal: true

module Treaty
  module Exceptions
    # Raised when a request does not match the `request` block of its version. The service is not called.
    #
    # The message is meant for the client. It names one attribute even if several are wrong: Treaty stops at
    # the first. To change the text of one attribute, give its option a `message:`. To translate the texts,
    # define the keys of `treaty.attributes` in the locale files of the application.
    #
    # If it is the service that breaks the contract, {Execution} is raised instead, and for a mistake in
    # the contract itself {Definition}.
    #
    # Rails answers 422. {Rejection} shows how to send the message to the client.
    #
    # @example
    #   request do
    #     string :title, required: { is: true, message: "Enter a title" }
    #     string :status, in: %w[draft published]
    #     array(:tags) { string :_self }
    #   end
    #
    #   # { "title": "Hello", "status": "archived" }
    #   # raises Validation: Attribute 'status' must be one of: draft, published. Got: 'archived'
    #
    #   # { "title": "Hello", "status": "draft", "tags": ["ruby", 7] }
    #   # raises Validation: Attribute 'tags[1]' must be a String, got Integer
    #
    #   # { "status": "draft" }
    #   # raises Validation: Enter a title
    class Validation < Rejection
    end
  end
end
