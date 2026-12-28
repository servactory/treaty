# frozen_string_literal: true

RSpec.describe "An answer when the application code fails" do
  let(:app) { build_app { post "notes", to: "notes#create" } }
  let(:caught) { [] }
  let(:reports) { [] }
  let(:page_of_rails) { Rails.public_path.join("500.html").read }
  let(:subscriber) do
    reports = self.reports

    Class.new do
      define_method(:report) { |error, handled:, **| reports << { error:, handled: } }
    end.new
  end

  around do |example|
    statuses = ActionDispatch::ExceptionWrapper.rescue_responses
    statuses["OutOfStock"] = :conflict
    example.run
  ensure
    statuses.delete("OutOfStock")
  end

  before do
    # The test environment answers only exceptions Rails knows, the others reach the example.
    settings = { "action_dispatch.show_exceptions" => :all, "action_dispatch.show_detailed_exceptions" => false }
    allow(Rails.application).to receive(:env_config).and_return(Rails.application.env_config.merge(settings))

    stub_const("OutOfStock", Class.new(StandardError))
    Rails.error.subscribe(subscriber)
  end

  after { Rails.error.unsubscribe(subscriber) }

  # Sends a request to a controller with one handler, the one for `Rejection`, which remembers what it has caught.
  def request_note(service, source: nil, &inventory)
    caught = self.caught
    inventory ||= proc { provide :posts, from: :load_posts } if source

    define_treaty_with_executor(service, name: "Notes::CreateTreaty")
    define_controller("NotesController") do
      treaty(:create, &inventory)
      define_method(:render_treaty_rejection_error) { |error| super(error.tap { caught << error }) }
      define_method(:load_posts) { source.call }
      private :load_posts
    end

    post "/notes", params: {}, as: :json, headers: version_header("1")
  end

  def expect_refusal(exception, status, message, cause: nil)
    expect(response).to have_http_status(status) & have_json_body(error: { message: })
    expect(caught).to match([an_instance_of(exception) & have_attributes(status:, cause:)])
    expect(reports).to be_empty
  end

  # The body is the page of Rails: it says nothing about the error, which goes to `Rails.error`.
  def expect_breakdown(exception, message, cause: nil)
    error = an_instance_of(exception) & have_attributes(message:, cause:)

    expect(response).to have_http_status(:internal_server_error) & have_attributes(body: page_of_rails)
    expect(caught + reports).to match([{ error:, handled: false }])
  end

  def servactory_service(&)
    Class.new(ApplicationService::Base, &)
  end

  def wrapped_service(&block)
    servactory_service do
      input :inventory, type: Treaty::Action::Executor::Inventory, required: false

      stage do
        wrap_in ->(methods:, **) { methods.call }
        make :run
      end

      define_method(:run, &block)
      private :run
    end
  end

  def service_with_rollback(error)
    servactory_service do
      stage do
        wrap_in ->(methods:, **) { methods.call }
        rollback :raise_again
        make :run
      end

      define_method(:run) { raise error }
      define_method(:raise_again) { |rescued| raise rescued }
    end
  end

  def service_with_fail_on(error, ...)
    servactory_service do
      fail_on!(...)
      make :run
      define_method(:run) { raise error }
      private :run
    end
  end

  it "is 404 with a general text for RecordNotFound", :aggregate_failures do
    request_note(->(**) { raise ActiveRecord::RecordNotFound, "Couldn't find Post" })

    expect_refusal(
      Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found",
      cause: an_instance_of(ActiveRecord::RecordNotFound) & have_attributes(message: "Couldn't find Post")
    )
  end

  it "is the status that the application gave to the exception", :aggregate_failures do
    request_note(->(**) { raise OutOfStock, "No more notes" })

    expect_refusal(
      Treaty::Exceptions::Rejection, 409, "Request rejected: Conflict", cause: an_instance_of(OutOfStock)
    )
  end

  it "is 422 with the text of fail!, whose type and meta are in cause", :aggregate_failures do
    request_note(
      servactory_service { define_method(:call) { fail!(:not_found, message: "No such note", meta: { id: 7 }) } }
    )

    expect_refusal(
      Treaty::Exceptions::Failure, 422, "No such note",
      cause: an_instance_of(ApplicationService::Exceptions::Failure) &
             have_attributes(type: :not_found, meta: { id: 7 })
    )
  end

  it "is 500 without the reason for any other error", :aggregate_failures do
    request_note(->(**) { raise "No connection" })

    expect_breakdown(
      Treaty::Exceptions::Execution,
      be_message_with_place(
        "Notes::CreateTreaty, version 1: Service raised RuntimeError (No connection)", __FILE__
      ),
      cause: an_instance_of(RuntimeError)
    )
  end

  it "is 500 if a source of provide fails", :aggregate_failures do
    request_note(->(inventory:) { { posts: inventory.posts } }, source: -> { raise "No connection" })

    expect_breakdown(
      Treaty::Exceptions::Execution,
      be_message_with_place("Inventory item 'posts' raised RuntimeError (No connection)", __FILE__),
      cause: an_instance_of(RuntimeError)
    )
  end

  it "is 500 if the error was caused by an exception with a status, which the handler does not see",
     :aggregate_failures do
    service = lambda do |**|
      raise ActiveRecord::RecordNotFound, "Couldn't find Post"
    rescue ActiveRecord::RecordNotFound
      raise "No connection"
    end

    request_note(service)

    expect_breakdown(
      Treaty::Exceptions::Execution,
      be_message_with_place(
        "Notes::CreateTreaty, version 1: Service raised RuntimeError (No connection) <- " \
        "ActiveRecord::RecordNotFound (Couldn't find Post)",
        __FILE__
      )
    )
  end

  describe "in a stage with wrap_in" do
    it "is 500 without the reason for NoMethodError", :aggregate_failures do
      request_note(wrapped_service { nil.title })

      expect_breakdown(
        Treaty::Exceptions::Execution,
        be_message_with_place(
          "Notes::CreateTreaty, version 1: Service raised NoMethodError (undefined method 'title' for nil)", __FILE__
        ),
        cause: an_instance_of(NoMethodError)
      )
    end

    {
      "KeyError" => -> { raise KeyError, "No price" },
      "RecordNotFound" => -> { raise ActiveRecord::RecordNotFound, "No price" },
      "fail! with a type, which Servactory replaces" => -> { fail!(:not_found, message: "No price") }
    }.each do |title, run|
      it "is 422 with the text of the error for #{title}", :aggregate_failures do
        request_note(wrapped_service { instance_exec(&run) })

        expect_refusal(
          Treaty::Exceptions::Failure, 422, "No price",
          cause: an_instance_of(ApplicationService::Exceptions::Failure) & have_attributes(type: :base)
        )
      end
    end

    it "is 500 for KeyError that rollback raises again", :aggregate_failures do
      error = KeyError.new("No price")

      request_note(service_with_rollback(error))

      expect_breakdown(
        Treaty::Exceptions::Execution,
        be_message_with_place("Notes::CreateTreaty, version 1: Service raised KeyError (No price)", __FILE__),
        cause: error
      )
    end

    it "is 404 for RecordNotFound that rollback raises again", :aggregate_failures do
      missing = ActiveRecord::RecordNotFound.new("Couldn't find Post")

      request_note(service_with_rollback(missing))

      expect_refusal(Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found", cause: missing)
    end

    it "is 500 that names the source of provide if it fails", :aggregate_failures do
      request_note(wrapped_service { inputs.inventory.posts }, source: -> { raise "No connection" })

      expect_breakdown(
        Treaty::Exceptions::Execution,
        be_message_with_place("Inventory item 'posts' raised RuntimeError (No connection)", __FILE__),
        cause: an_instance_of(RuntimeError)
      )
    end

    it "is 500 if a nested contract rejects its request", :aggregate_failures do
      nested = build_contract(request: proc { string :title }, name: "NestedTreaty")

      request_note(wrapped_service { nested.call })

      expect_breakdown(
        Treaty::Exceptions::Execution,
        be_message_with_place(
          "Notes::CreateTreaty, version 1: Service raised Treaty::Exceptions::Validation " \
          "(Attribute 'title' is required but was not provided or is empty)",
          "spec/support/contract_helper.rb"
        )
      )
    end
  end

  describe "in a service with fail_on!" do
    before { stub_const("PaymentDeclined", Class.new(StandardError)) }

    {
      "the text of the error" => ["PaymentDeclined", nil, "No money"],
      "the text of the error that the service gives itself" =>
        ["PaymentDeclined", ->(exception:) { exception.message }, "No money"],
      "a text of the service" => ["PaymentDeclined", ->(**) { "Use another card" }, "Use another card"],
      "the text of an exception with a status" => ["ActiveRecord::RecordNotFound", nil, "No money"]
    }.each do |title, (exception, text, message)|
      it "is 422 with #{title}", :aggregate_failures do
        request_note(service_with_fail_on(exception.constantize.new("No money"), exception.constantize, &text))

        expect_refusal(
          Treaty::Exceptions::Failure, 422, message,
          cause: an_instance_of(ApplicationService::Exceptions::Failure)
        )
      end
    end

    it "is 500 for NoMethodError even with a text", :aggregate_failures do
      error = NoMethodError.new("undefined method 'title' for nil")

      request_note(service_with_fail_on(error, NoMethodError) { |**| "No such note" })

      expect_breakdown(
        Treaty::Exceptions::Execution,
        be_message_with_place(
          "Notes::CreateTreaty, version 1: Service raised NoMethodError (undefined method 'title' for nil)", __FILE__
        ),
        cause: error
      )
    end
  end

  it "is the status of the exception that the service of a nested contract raised", :aggregate_failures do
    nested = define_treaty_with_executor(
      ->(**) { raise ActiveRecord::RecordNotFound, "Couldn't find Post" }, name: "NestedTreaty"
    )

    request_note(->(**) { nested.call!(version: "1", params: {}).data })

    expect_refusal(
      Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found",
      cause: an_instance_of(ActiveRecord::RecordNotFound)
    )
  end
end
