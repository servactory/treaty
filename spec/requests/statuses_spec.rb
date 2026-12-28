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

  def send_note
    post "/notes", params: { title: "Hello" }, as: :json, headers: version_header("1")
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

    it "is known to Rails without a handler", :aggregate_failures do
      define_controller("NotesController", parent: ActionController::API) { treaty :create }

      rejections.each { |version, (status, _message)| expect(answer_to(version)).to have_http_status(status) }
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

  describe "of an exception raised by the application" do
    before { stub_const("OutOfStock", Class.new(Treaty::Exceptions::Failure)) }

    def answer_with(&)
      define_controller("NotesController", parent: ActionController::API) { define_method(:create, &) }
      send_note
      response
    end

    it "is the status the application gave to a subclass", :aggregate_failures do
      statuses = ActionDispatch::ExceptionWrapper.rescue_responses
      statuses["OutOfStock"] = :conflict

      expect(answer_with { raise OutOfStock }).to have_http_status(:conflict)
      expect(OutOfStock.new.status).to eq(409)
    ensure
      statuses.delete("OutOfStock")
    end

    it "is the status the application gave to an exception of Treaty", :aggregate_failures do
      statuses = ActionDispatch::ExceptionWrapper.rescue_responses
      original = statuses["Treaty::Exceptions::Deprecated"]
      statuses["Treaty::Exceptions::Deprecated"] = :forbidden

      expect(answer_with { raise Treaty::Exceptions::Deprecated }).to have_http_status(:forbidden)
      expect(Treaty::Exceptions::Deprecated.new.status).to eq(403)
    ensure
      statuses["Treaty::Exceptions::Deprecated"] = original
    end

    it "is 500 for a subclass the application gave no status", :aggregate_failures do
      answer_every_exception

      expect(answer_with { raise OutOfStock }).to have_http_status(:internal_server_error)
      expect(OutOfStock.new.status).to eq(500)
    end
  end
end
