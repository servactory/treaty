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

  def raise_definition(message)
    raise_with_status(Treaty::Exceptions::Definition, 500, message)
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

  describe "with a name in the plural or ending in s" do
    let(:app) do
      build_app do
        %w[analytics bulk_updates status].each { |action| post "notes/#{action}", to: "notes##{action}" }
      end
    end

    { analytics: "AnalyticsTreaty", bulk_updates: "BulkUpdatesTreaty", status: "StatusTreaty" }
      .each do |action, class_name|
        it "is #{class_name} for #{action}" do
          define_named_treaty("Notes::#{class_name}")
          define_controller("NotesController") { treaty action }

          send_note "/notes/#{action}"

          expect(response).to have_http_status(:ok) & have_json_body(contract: "Notes::#{class_name}")
        end
      end
  end

  describe "that a controller inherits" do
    before { define_controller("NotesController") { treaty :create } }

    def define_child(&)
      define_controller("Admin::NotesController", parent: NotesController, &)
    end

    it "is the contract of the parent if the child has none" do
      define_child

      send_note "/admin/notes"

      expect(response).to have_http_status(:ok) & have_json_body(contract: "Notes::CreateTreaty")
    end

    it "is the contract of the child if it has one" do
      define_named_treaty("Admin::Notes::CreateTreaty")
      define_child

      send_note "/admin/notes"

      expect(response).to have_http_status(:ok) & have_json_body(contract: "Admin::Notes::CreateTreaty")
    end

    it "is the contract of the nearest parent" do
      define_named_treaty("Drafts::CreateTreaty")
      define_controller("DraftsController", parent: NotesController)
      define_controller("Admin::NotesController", parent: DraftsController)

      send_note "/admin/notes"

      expect(response).to have_http_status(:ok) & have_json_body(contract: "Drafts::CreateTreaty")
    end

    it "is the contract of the parent if the child calls super" do
      define_child do
        def create
          super
          response.headers["X-Admin"] = "yes"
        end
      end

      send_note "/admin/notes"

      expect(response).to have_json_body(contract: "Notes::CreateTreaty") & have_attributes(headers: include("X-Admin"))
    end

    it "is the contract of the parent if the child has no name" do
      child = Class.new(NotesController)
      routes = build_app { post "notes", to: child.action(:create) }

      answer = Rack::MockRequest.new(routes).post("/notes", "HTTP_ACCEPT" => version_header("1")["Accept"])

      expect([answer.status, JSON.parse(answer.body)]).to eq([200, { "contract" => "Notes::CreateTreaty" }])
    end

    it "is not the contract of the parent if the child declares the action itself" do
      define_child { treaty :create }

      expect { send_note "/admin/notes" }
        .to raise_definition("Treaty class not found. Tried: Admin::Notes::CreateTreaty")
    end

    it "is not the contract of the parent if treaty_class_name of the child names a missing one" do
      define_child { def treaty_class_name = "Contracts::NewNote" }

      expect { send_note "/admin/notes" }.to raise_definition("Treaty class not found. Tried: Contracts::NewNote")
    end
  end

  describe "that does not exist" do
    it "is Definition with the name" do
      define_controller("Admin::NotesController") { treaty :create }

      expect { send_note "/admin/notes" }
        .to raise_definition("Treaty class not found. Tried: Admin::Notes::CreateTreaty").without_cause
    end

    it "is Definition with every name if the action is inherited" do
      define_controller("DraftsController") { treaty :create }
      define_controller("Admin::NotesController", parent: DraftsController)

      expect { send_note "/admin/notes" }
        .to raise_definition("Treaty class not found. Tried: Admin::Notes::CreateTreaty, Drafts::CreateTreaty")
    end

    it "is Definition if no controller has a name" do
      controller = Class.new(ApplicationController) { treaty :create }
      routes = build_app { post "notes", to: controller.action(:create) }

      expect { Rack::MockRequest.new(routes).post("/notes") }
        .to raise_definition("Treaty class not found. Tried: #{controller}::CreateTreaty")
    end
  end

  describe "with a mistake in its file" do
    {
      "a misspelled constant" => [
        "class Drafts::CreateTreaty < Treaty::Action::Base\n  LIMIT = DEFAULT_LIMIT\nend\n",
        NameError, "uninitialized constant Drafts::CreateTreaty::DEFAULT_LIMIT"
      ],
      "a misspelled name of the class" => [
        "class Drafts::CreateTraety < Treaty::Action::Base\nend\n",
        Zeitwerk::NameError, %r{\Aexpected file .+/create_treaty\.rb to define constant Drafts::CreateTreaty, but didn't\z}
      ],
      "a missing parent with the same last name" => [
        "class Drafts::CreateTreaty < Drafts::V2::CreateTreaty\nend\n",
        NameError, "uninitialized constant Drafts::V2::CreateTreaty"
      ],
      "NameError raised by hand" => ['raise NameError, "No adapter"', NameError, "No adapter"]
    }.each do |title, (code, error, message)|
      it "is the error itself for #{title}, and the contract of the parent is not used" do
        define_controller("NotesController") { treaty :create }
        define_controller("DraftsController", parent: NotesController)
        routes = build_app { post "drafts", to: "drafts#create" }

        with_autoloaded(
          "drafts/create_treaty.rb" => code,
          "drafts/v2/index_treaty.rb" => "class Drafts::V2::IndexTreaty < Treaty::Action::Base\nend\n"
        ) do
          expect { Rack::MockRequest.new(routes).post("/drafts") }
            .to raise_error(an_instance_of(error).and(having_attributes(message: a_string_matching(message))))
        end
      end
    end
  end

  describe "in the second argument of treaty" do
    before { define_named_treaty("Contracts::NewNote") }

    it "is used in place of the one with the name of the action" do
      define_controller("NotesController") { treaty :create, Contracts::NewNote }

      send_note "/notes"

      expect(response).to have_http_status(:ok) & have_json_body(contract: "Contracts::NewNote")
    end

    it "is used for an alias, in a child and in place of an overridden treaty_class", :aggregate_failures do
      define_controller("NotesController") do
        treaty :create, Contracts::NewNote
        alias_method :publish, :create

        def treaty_class = Notes::CreateTreaty
      end
      define_named_treaty("Admin::Notes::CreateTreaty")
      define_controller("Admin::NotesController", parent: NotesController)

      ["/notes", "/notes/publish", "/admin/notes"].each do |path|
        send_note path

        expect(response).to have_http_status(:ok) & have_json_body(contract: "Contracts::NewNote")
      end
    end

    it "gets what the block provides" do
      define_treaty_with_executor(
        ->(inventory:) { { author: inventory.author } }, name: "Contracts::NewNote", response: proc { string :author }
      )
      define_controller("NotesController") { treaty(:create, Contracts::NewNote) { provide :author, from: "Ann" } }

      send_note "/notes"

      expect(response).to have_http_status(:ok) & have_json_body(author: "Ann")
    end

    {
      "a name" => ["Contracts::NewNote", "String: Contracts::NewNote"],
      "another class" => [String, "Class: String"],
      "a module" => [Comparable, "Module: Comparable"],
      "the base class" => [Treaty::Action::Base, "Class: Treaty::Action::Base"]
    }.each do |title, (value, got)|
      it "is Definition for #{title} when the controller is loaded" do
        expect { define_controller("NotesController") { treaty :create, value } }.to raise_definition(
          "Action 'create' expects a Treaty::Action::Base subclass, got #{got}"
        )
      end
    end
  end
end
