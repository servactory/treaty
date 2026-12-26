# frozen_string_literal: true

RSpec.describe "Contract of an action" do
  let(:app) do
    build_app do
      post "notes", to: "notes#create"
      post "notes/publish", to: "notes#publish"
      post "admin/notes", to: "admin/notes#create"
    end
  end

  def define_named_treaty(name)
    build_contract(name:, response: proc { string :contract }, returns: { contract: name })
  end

  def send_note(path)
    post path, params: { title: "Hello" }, as: :json, headers: version_header("1")
  end

  before { define_named_treaty("Notes::CreateTreaty") }

  it "is looked up in the namespace of the controller" do
    define_named_treaty("Admin::Notes::CreateTreaty")
    define_controller("Admin::NotesController") { treaty :create }

    send_note "/admin/notes"

    expect(response).to have_http_status(:ok) & have_json_body(contract: "Admin::Notes::CreateTreaty")
  end

  it "has the name of the alias if the action is called by an alias" do
    define_named_treaty("Notes::PublishTreaty")
    define_controller("NotesController") do
      treaty :create
      alias_method :publish, :create
    end

    send_note "/notes/publish"

    expect(response).to have_http_status(:ok) & have_json_body(contract: "Notes::PublishTreaty")
  end

  it "is the class that treaty_class of the application returns" do
    define_named_treaty("Contracts::NewNote")
    define_controller("NotesController") do
      treaty :create

      def treaty_class = Contracts::NewNote
    end

    send_note "/notes"

    expect(response).to have_http_status(:ok) & have_json_body(contract: "Contracts::NewNote")
  end

  it "has the name that treaty_class_name of the application returns" do
    define_named_treaty("Contracts::NewNote")
    define_controller("NotesController") do
      treaty :create

      def treaty_class_name = "Contracts::NewNote"
    end

    send_note "/notes"

    expect(response).to have_http_status(:ok) & have_json_body(contract: "Contracts::NewNote")
  end

  it "answers in a controller that inherits from ActionController::Base" do
    define_controller("NotesController", parent: ActionController::Base) { treaty :create }

    send_note "/notes"

    expect(response).to have_http_status(:ok) & have_json_body(contract: "Notes::CreateTreaty")
  end

  it "gets only params if treaty has no block", :aggregate_failures do
    arguments = nil
    define_treaty_with_executor(
      lambda do |**received|
        arguments = received
        { id: "1" }
      end,
      name: "Notes::CreateTreaty", request: proc { string :title }, response: proc { string :id }
    )
    define_controller("NotesController") { treaty :create }

    send_note "/notes"

    expect(response).to have_http_status(:ok) & have_json_body(id: "1")
    expect(arguments).to eq(params: { title: "Hello" })
  end
end
