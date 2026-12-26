# frozen_string_literal: true

RSpec.describe "Status of an answer" do
  let(:app) { build_app { post "notes", to: "notes#create" } }

  before { define_controller("NotesController") { treaty :create } }

  def define_treaty_with_status(status)
    define_treaty("Notes::CreateTreaty") do
      version 1 do
        request { string :title }
        response(status) { string :id }
        delegate_to ->(**) { { id: "1" } }
      end
    end
  end

  def send_note(headers = version_header("1"))
    post "/notes", params: { title: "Hello" }, as: :json, headers:
  end

  # The test environment answers only exceptions Rails knows, the others reach the example.
  def answer_every_exception
    settings = { "action_dispatch.show_exceptions" => :all, "action_dispatch.show_detailed_exceptions" => false }
    allow(Rails.application).to receive(:env_config).and_return(Rails.application.env_config.merge(settings))
  end

  it "is 204 without a body if the contract declares response 204", :aggregate_failures do
    define_treaty_with_status(204)

    send_note

    expect(response).to have_http_status(:no_content)
    expect(response.body).to eq("")
  end

  it "is 201 if the contract declares response :created" do
    define_treaty_with_status(:created)

    send_note

    expect(response).to have_http_status(:created) & have_json_body(id: "1")
  end

  it "is 400 if the request names no version and the contract has no default one" do
    define_treaty_with_status(200)

    send_note({})

    expect(response).to(
      have_http_status(:bad_request) &
      have_json_body(error: { message: "Specified version is required for validation" })
    )
  end

  describe "of a rejected request" do
    let(:rejections) do
      {
        "2" => [422, "Attribute 'title' is required but was not provided or is empty"],
        nil => [400, "Specified version is required for validation"],
        "3" => [404, "Version 3 not found in treaty definition"],
        "1" => [410, "Version 1 is deprecated and cannot be used"]
      }
    end

    before do
      define_treaty("Notes::CreateTreaty") do
        version 1 do
          deprecated true
          request { string :title }
          response(200) { string :id }
          delegate_to ->(**) { { id: "1" } }
        end

        version 2 do
          request { string :title, :required }
          response(200) { string :id }
          delegate_to ->(**) { { id: "1" } }
        end
      end
    end

    def answer_to(version)
      post "/notes", params: {}, as: :json, headers: version ? version_header(version) : {}
      response
    end

    context "without a handler" do
      before { define_controller("NotesController", parent: ActionController::API) { treaty :create } }

      it "is 422 if the data does not match the contract" do
        expect(answer_to("2")).to have_http_status(:unprocessable_content)
      end

      it "is 400 if the request names no version and the contract has no default one" do
        expect(answer_to(nil)).to have_http_status(:bad_request)
      end

      it "is 404 if the contract has no such version" do
        expect(answer_to("3")).to have_http_status(:not_found)
      end

      it "is 410 if the version is deprecated" do
        expect(answer_to("1")).to have_http_status(:gone)
      end
    end

    it "is the same with one handler, which also shows the reason", :aggregate_failures do
      rejections.each do |version, (status, message)|
        expect(answer_to(version)).to have_http_status(status) & have_json_body(error: { message: })
      end
    end
  end

  it "is 500 if the service breaks the contract" do
    define_treaty("Notes::CreateTreaty") do
      version 1 do
        request { string :title }
        response(200) { string :id, :required }
        delegate_to ->(**) { {} }
      end
    end

    answer_every_exception

    send_note

    expect(response).to have_http_status(:internal_server_error)
  end

  describe "if a source of provide fails" do
    before do
      define_controller("NotesController") do
        treaty(:create) { provide :posts, from: :load_posts }
        define_method(:load_posts) { raise(params[:title] == "Missing" ? ActiveRecord::RecordNotFound : "No connection") }
      end
      define_treaty_with_executor(->(inventory:) { { unused: inventory.posts } }, name: "Notes::CreateTreaty")
    end

    it "is the status of the exception, with the handler" do
      post "/notes", params: { title: "Missing" }, as: :json, headers: version_header("1")

      expect(response).to(
        have_http_status(:not_found) & have_json_body(error: { message: "Request rejected: Not Found" })
      )
    end

    it "is 500 without the handler and without the text of the exception", :aggregate_failures do
      answer_every_exception

      send_note

      expect(response).to have_http_status(:internal_server_error)
      expect(response.body).not_to include("No connection")
    end
  end

  describe "of an exception raised by the application" do
    before { stub_const("OutOfStock", Class.new(Treaty::Exceptions::Failure)) }

    def answer_with(&)
      define_controller("NotesController", parent: ActionController::API) { define_method(:create, &) }
      send_note
      response
    end

    it "is 422 for a Failure" do
      expect(answer_with { raise Treaty::Exceptions::Failure, "Sold out" }).to have_http_status(:unprocessable_content)
    end

    it "is the status of the cause for a Rejection" do
      answer = answer_with do
        raise ActiveRecord::RecordNotFound
      rescue ActiveRecord::RecordNotFound
        raise Treaty::Exceptions::Rejection, "Request rejected: Not Found"
      end

      expect(answer).to have_http_status(:not_found)
    end

    it "is the status the application gave to a subclass", :aggregate_failures do
      statuses = ActionDispatch::ExceptionWrapper.rescue_responses
      statuses["OutOfStock"] = :conflict

      expect(answer_with { raise OutOfStock }).to have_http_status(:conflict)
      expect(OutOfStock.new.status).to eq(409)
    ensure
      statuses.delete("OutOfStock")
    end

    it "is 500 for a subclass the application gave no status", :aggregate_failures do
      answer_every_exception

      expect(answer_with { raise OutOfStock }).to have_http_status(:internal_server_error)
      expect(OutOfStock.new.status).to eq(500)
    end
  end

  describe "in `status` of an exception" do
    {
      Treaty::Exceptions::Validation => 422,
      Treaty::Exceptions::Failure => 422,
      Treaty::Exceptions::SpecifiedVersionNotFound => 400,
      Treaty::Exceptions::VersionNotFound => 404,
      Treaty::Exceptions::Deprecated => 410
    }.each do |exception, status|
      it "is #{status} for #{exception}" do
        expect(exception.new.status).to eq(status)
      end
    end

    it "is the status of the cause for a Rejection" do
      expect do
        raise ActiveRecord::RecordNotFound
      rescue ActiveRecord::RecordNotFound
        raise Treaty::Exceptions::Rejection
      end.to raise_error(an_instance_of(Treaty::Exceptions::Rejection) & have_attributes(status: 404))
    end

    it "is known to an initializer of the application, before ActionView is loaded" do
      output = run_ruby(<<~RUBY)
        require "rails"
        require "active_model"
        require "treaty"

        class Probe < Rails::Application
          config.eager_load = false
          config.logger = Logger.new(nil)

          initializer("probe", after: "action_dispatch.configure") do
            puts Treaty::Exceptions::Deprecated.new.status, Object.const_defined?(:ActionView)
          end
        end

        Probe.initialize!
      RUBY

      expect(output.lines(chomp: true)).to eq(%w[410 false])
    end
  end

  it "is the one the application set in `rescue_responses`, in the answer and in `status`" do
    output = run_ruby(<<~RUBY)
      require "action_controller/railtie"
      require "active_model"
      require "treaty"

      class Probe < Rails::Application
        config.eager_load = false
        config.logger = Logger.new(nil)
        config.secret_key_base = "secret"
        config.action_dispatch.rescue_responses["Treaty::Exceptions::Deprecated"] = :forbidden
      end

      class NotesController < ActionController::API
        def index = raise(Treaty::Exceptions::Deprecated)
      end

      Probe.initialize!
      Probe.routes.draw { get "notes", to: "notes#index" }

      puts Rack::MockRequest.new(Probe).get("/notes", "HTTP_ACCEPT" => "application/json").status
      puts Treaty::Exceptions::Deprecated.new.status
    RUBY

    expect(output.lines(chomp: true)).to eq(%w[403 403])
  end
end
