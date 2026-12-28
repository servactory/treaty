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

  def servactory_service(base = ApplicationService::Base, &)
    Class.new(base, &)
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

  refusals = {
    "RecordNotFound" => {
      source: -> { raise ActiveRecord::RecordNotFound, "Couldn't find Post" },
      exception: Treaty::Exceptions::Rejection,
      status: 404,
      message: "Request rejected: Not Found",
      cause: -> { an_instance_of(ActiveRecord::RecordNotFound) & have_attributes(message: "Couldn't find Post") }
    },
    "RecordInvalid" => {
      source: -> { raise ActiveRecord::RecordInvalid },
      exception: Treaty::Exceptions::Rejection,
      status: 422,
      # The name of the status depends on the version of Rack.
      message: /\ARequest rejected: Unprocessable (Content|Entity)\z/,
      cause: -> { an_instance_of(ActiveRecord::RecordInvalid) }
    },
    "an exception that the application gave a status" => {
      source: -> { raise OutOfStock, "No more notes" },
      exception: Treaty::Exceptions::Rejection,
      status: 409,
      message: "Request rejected: Conflict",
      cause: -> { an_instance_of(OutOfStock) & have_attributes(message: "No more notes") }
    },
    "fail! with a type" => {
      source: lambda do
        servactory_service do
          define_method(:call) { fail!(:not_found, message: "No such note", meta: { id: 7 }) }
        end.call!
      end,
      exception: Treaty::Exceptions::Failure,
      status: 422,
      message: "No such note",
      cause: lambda do
        an_instance_of(ApplicationService::Exceptions::Failure) & have_attributes(type: :not_found, meta: { id: 7 })
      end
    },
    "fail! without a type" => {
      source: -> { servactory_service { define_method(:call) { fail!(message: "Sold out") } }.call! },
      exception: Treaty::Exceptions::Failure,
      status: 422,
      message: "Sold out",
      cause: -> { an_instance_of(ApplicationService::Exceptions::Failure) & have_attributes(type: :base, meta: nil) }
    },
    "a Failure raised by hand" => {
      source: -> { raise Treaty::Exceptions::Failure, "Sold out" },
      exception: Treaty::Exceptions::Failure,
      status: 422,
      message: "Sold out",
      cause: -> {}
    }
  }

  breakdowns = {
    "NoMethodError" => {
      source: -> { nil.title },
      raised: "NoMethodError (undefined method 'title' for nil)",
      cause: -> { an_instance_of(NoMethodError) }
    },
    "RuntimeError" => {
      source: -> { raise "No connection" },
      raised: "RuntimeError (No connection)",
      cause: -> { an_instance_of(RuntimeError) & have_attributes(message: "No connection") }
    },
    "NameError" => {
      source: -> { MissingNote },
      raised: "NameError (uninitialized constant MissingNote)",
      cause: -> { an_instance_of(NameError) & have_attributes(name: :MissingNote) }
    },
    "ArgumentError" => {
      source: -> { Integer("ten") },
      raised: "ArgumentError (invalid value for Integer(): \"ten\")",
      cause: -> { an_instance_of(ArgumentError) }
    },
    "Input of Servactory" => {
      source: -> { servactory_service(Servactory::Base) { input :limit, type: Integer }.call! },
      raised: "Servactory::Exceptions::Input ([] Required input `limit` is missing)",
      raised_in: %r{/lib/servactory/},
      cause: -> { an_instance_of(Servactory::Exceptions::Input) }
    },
    "Internal of Servactory" => {
      source: lambda do
        servactory_service(Servactory::Base) do
          internal :limit, type: Integer
          define_method(:call) { internals.limit = "ten" }
        end.call!
      end,
      raised: "Servactory::Exceptions::Internal " \
              "([] Wrong type of internal attribute `limit`, expected `Integer`, got `String`)",
      raised_in: %r{/lib/servactory/},
      cause: -> { an_instance_of(Servactory::Exceptions::Internal) }
    },
    "Output of Servactory" => {
      source: lambda do
        servactory_service(Servactory::Base) do
          output :limit, type: Integer
          define_method(:call) { outputs.limit = "ten" }
        end.call!
      end,
      raised: "Servactory::Exceptions::Output " \
              "([] Wrong type of output attribute `limit`, expected `Integer`, got `String`)",
      raised_in: %r{/lib/servactory/},
      cause: -> { an_instance_of(Servactory::Exceptions::Output) }
    },
    "a request rejected by a nested contract" => {
      source: -> { build_contract(request: proc { string :title }, name: "NestedTreaty").call },
      raised: "Treaty::Exceptions::Validation (Attribute 'title' is required but was not provided or is empty)",
      raised_in: "spec/support/contract_helper.rb",
      cause: -> {}
    }
  }

  shared_examples "a place that does not change the answer" do |place|
    refusals.each do |title, expected|
      it "is #{expected[:status]} with the reason for #{title}", :aggregate_failures do
        fail_with(expected[:source])

        expect_refusal(
          expected[:exception], expected[:status], expected[:message], cause: instance_exec(&expected[:cause])
        )
      end
    end

    breakdowns.each do |title, expected|
      it "is 500 without the reason for #{title}", :aggregate_failures do
        message = be_message_with_place("#{place} raised #{expected[:raised]}", expected[:raised_in] || __FILE__)

        fail_with(expected[:source])

        expect_breakdown(Treaty::Exceptions::Execution, message, cause: instance_exec(&expected[:cause]))
      end
    end

    it "is 500 for NotImplementedError, which stays as it is", :aggregate_failures do
      fail_with(-> { raise NotImplementedError, "Not ready" })

      expect_breakdown(NotImplementedError, "Not ready")
    end
  end

  ExecutorCatalog.names.each do |kind|
    title = ExecutorCatalog.fetch(kind).title

    describe "in #{title}" do
      define_method(:fail_with) do |source|
        example = self

        request_note(ExecutorCatalog.build(kind) { example.instance_exec(&source) })
      end

      it_behaves_like "a place that does not change the answer", "Notes::CreateTreaty, version 1: Service"
    end

    describe "in a source of provide that #{title} reads" do
      define_method(:fail_with) do |source|
        service = ExecutorCatalog.build(kind) { |_params, inventory| inventory.posts }

        request_note(service, source: -> { instance_exec(&source) })
      end

      it_behaves_like "a place that does not change the answer", "Inventory item 'posts'"
    end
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

  describe "inside an around_action of the application, from code that is not in app" do
    def request_note_inside_action(service)
      define_treaty_with_executor(service, name: "Notes::CreateTreaty")
      define_controller("NotesController") do
        # The backtrace has to show a line of the application.
        class_eval(<<~RUBY, Rails.root.join("app/controllers/notes_controller.rb").to_s, 1) # rubocop:disable Style/EvalWithLocation
          around_action :switch_locale
          treaty :create

          def switch_locale(&) = I18n.with_locale(:en, &)
        RUBY
      end

      post "/notes", params: {}, as: :json, headers: version_header("1")
    end

    it "is 500 that names the line that failed and keeps the error in cause", :aggregate_failures do
      request_note_inside_action(->(**) { {}.fetch(:id) })

      expect_breakdown(
        Treaty::Exceptions::Execution,
        be_message_with_place(
          "Notes::CreateTreaty, version 1: Service raised KeyError (key not found: :id)", __FILE__
        ),
        cause: an_instance_of(KeyError)
      )
    end

    it "is 500 that names the line that failed without a cause", :aggregate_failures do
      nested = build_contract(request: proc { string :title }, name: "NestedTreaty")

      request_note_inside_action(->(**) { nested.call })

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

  describe "in a Servactory service that calls fail! itself" do
    it "is 422 with its text if there is no type", :aggregate_failures do
      request_note(servactory_service { define_method(:call) { fail!(message: "Sold out") } })

      expect_refusal(
        Treaty::Exceptions::Failure, 422, "Sold out",
        cause: an_instance_of(ApplicationService::Exceptions::Failure) & have_attributes(type: :base, meta: nil)
      )
    end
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

  it "is 500 if the service misspells an output of another Servactory service", :aggregate_failures do
    report = servactory_service do
      output :title, type: String
      define_method(:call) { outputs.title = "Hello" }
    end

    request_note(->(**) { { unused: report.call!.titel } })

    expect_breakdown(
      Treaty::Exceptions::Execution,
      be_message_with_place(
        "Notes::CreateTreaty, version 1: Service raised " \
        "NoMethodError (undefined method 'titel' for an instance of ApplicationService::Result)",
        %r{/lib/servactory/result\.rb\z}
      ),
      cause: an_instance_of(NoMethodError)
    )
  end

  describe "in the service of a nested contract" do
    def request_note_with_nested(service)
      nested = define_treaty_with_executor(service, name: "NestedTreaty")

      request_note(->(**) { nested.call!(version: "1", params: {}).data })
    end

    it "is the status of the exception", :aggregate_failures do
      request_note_with_nested(->(**) { raise ActiveRecord::RecordNotFound, "Couldn't find Post" })

      expect_refusal(
        Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found",
        cause: an_instance_of(ActiveRecord::RecordNotFound)
      )
    end

    it "is 422 with its text for fail!", :aggregate_failures do
      request_note_with_nested(servactory_service { define_method(:call) { fail!(message: "Sold out") } })

      expect_refusal(
        Treaty::Exceptions::Failure, 422, "Sold out", cause: an_instance_of(ApplicationService::Exceptions::Failure)
      )
    end
  end

  describe "in the choice of a version of a nested contract" do
    let(:nested) do
      define_treaty("NestedTreaty") do
        version 1 do
          deprecated true
          response 204
          delegate_to -> {}
        end
      end
    end

    {
      nil => "SpecifiedVersionNotFound (Specified version is required for validation)",
      "9" => "VersionNotFound (Version 9 not found in treaty definition)",
      "1" => "Deprecated (Version 1 is deprecated and cannot be used)"
    }.each do |version, raised|
      it "is 500 for the version #{version.inspect}", :aggregate_failures do
        contract = nested

        request_note(->(**) { contract.call!(version:, params: {}) })

        expect_breakdown(
          Treaty::Exceptions::Execution,
          be_message_with_place(
            "Notes::CreateTreaty, version 1: Service raised Treaty::Exceptions::#{raised}",
            __FILE__
          )
        )
      end
    end
  end

  describe "in the block of treaty, which runs on a request" do
    {
      "a name that is taken" => [
        proc { 2.times { provide :posts } },
        Treaty::Exceptions::Definition,
        "Inventory item 'posts' is already declared in treaty block for action 'create'"
      ],
      "a name that every object has" => [
        proc { provide :hash },
        Treaty::Exceptions::Definition,
        "Inventory name 'hash' is reserved, because `inventory` itself has this method. Use another name"
      ],
      "a name that is not a symbol" => [
        proc { provide "posts" },
        Treaty::Exceptions::Definition,
        'Inventory name must be a Symbol, got "posts". Use: provide :name, from: :source OR provide :name'
      ],
      "nil as a source" => [
        proc { provide :posts, from: nil },
        Treaty::Exceptions::Definition,
        "Inventory source cannot be nil. Provide a Symbol (method name), Proc/Lambda, or direct value"
      ],
      "a misspelled provide" => [
        proc { provid :posts },
        Treaty::Exceptions::Definition,
        "Unknown method 'provid' in treaty block for action 'create'. Only 'provide' method is supported. " \
        "Use: provide :name, from: :source OR provide :name"
      ],
      "a misspelled from" => [
        proc { provide :posts, form: :load_posts },
        ArgumentError,
        "unknown keyword: :form"
      ]
    }.each do |title, (inventory, exception, message)|
      it "is 500 for #{title}", :aggregate_failures do
        request_note(->(**) { {} }, &inventory)

        expect_breakdown(exception, message)
      end
    end
  end

  describe "without a controller" do
    include_context "with the Rails log"

    def error_of(service, **)
      define_treaty_with_executor(service).call!(version: "1", params: {}, **)
      nil
    rescue Treaty::Exceptions::Base => e
      e
    end

    it "leaves one line in the log if the client gets only a status", :aggregate_failures do
      line = __LINE__ + 1
      error = error_of(->(**) { raise ActiveRecord::RecordNotFound, "Couldn't find Post" })

      expect(error).to be_an_instance_of(Treaty::Exceptions::Rejection)
      expect(log.string).to match(
        /\AINFO\ TestTreaty,\ version\ 1:\ Service\ raised\ ActiveRecord::RecordNotFound\ \(Couldn't\ find\ Post\),
        \ #{Regexp.escape(__FILE__)}:#{line}:in\ [^\n]+\n\z/x
      )
      expect(reports).to be_empty
    end

    it "leaves one line in the log if a source of provide is refused", :aggregate_failures do
      line = __LINE__ + 1
      inventory = build_inventory { provide :posts, from: -> { raise ActiveRecord::RecordNotFound, "No posts" } }
      error = error_of(->(inventory:, **) { inventory.posts }, inventory:)

      expect(error).to be_an_instance_of(Treaty::Exceptions::Rejection)
      expect(log.string).to match(
        /\AINFO\ Inventory\ item\ 'posts'\ raised\ ActiveRecord::RecordNotFound\ \(No\ posts\),
        \ #{Regexp.escape(__FILE__)}:#{line}:in\ [^\n]+\n\z/x
      )
      expect(reports).to be_empty
    end

    {
      "a refusal with a text" => [
        ->(**) { raise Treaty::Exceptions::Failure, "Sold out" }, Treaty::Exceptions::Failure, "Sold out"
      ],
      "fail! of a service" => [
        Class.new(ApplicationService::Base) { define_method(:call) { fail!(message: "Sold out") } },
        Treaty::Exceptions::Failure, "Sold out"
      ],
      "a breakdown" => [
        ->(**) { raise "No connection" }, Treaty::Exceptions::Execution,
        "TestTreaty, version 1: Service raised RuntimeError (No connection)", __FILE__
      ]
    }.each do |title, (service, exception, text, file)|
      it "leaves nothing in the log and in Rails.error for #{title}", :aggregate_failures do
        message = file ? be_message_with_place(text, file) : text

        expect(error_of(service)).to be_an_instance_of(exception) & have_attributes(message:)
        expect(log.string).to eq("")
        expect(reports).to be_empty
      end
    end

    it "shows the service in the backtrace if the cause is left out", :aggregate_failures do
      nested = define_treaty_with_executor(->(**) { {} }, request: proc { string :title }, name: "NestedTreaty")
      line = __LINE__ + 1
      error = error_of(->(**) { nested.call!(version: "1", params: {}) })

      expect(error).to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(
        message: be_message_with_place(
          "TestTreaty, version 1: Service raised Treaty::Exceptions::Validation " \
          "(Attribute 'title' is required but was not provided or is empty)",
          __FILE__
        ),
        cause: nil
      )
      expect(error.backtrace.grep_v(%r{/lib/treaty/}).first).to start_with("#{__FILE__}:#{line}:")
    end
  end
end
