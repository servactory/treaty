# frozen_string_literal: true

RSpec.describe "Values" do
  let(:app) { build_app { resources :notes, only: %i[index show create] } }

  before do
    define_controller("NotesController") do
      treaty :index
      treaty :show
      treaty :create
    end
  end

  def expect_rejection_of(attribute, contract)
    expect(response).to(
      have_http_status(:unprocessable_content) &
      have_json_body(error: { message: a_string_including("'#{attribute}'") })
    )
    expect(contract).not_to be_called
  end

  describe "in a JSON request" do
    def send_json(params, path: "/notes")
      post path, params:, as: :json, headers: version_header("1")
    end

    it "keep the types of numbers, booleans and null" do
      contract = build_contract(
        name: "Notes::CreateTreaty",
        request: proc do
          integer :position
          boolean :published
          boolean :archived
          string :summary, :optional
        end
      )

      send_json({ position: 3, published: true, archived: false, summary: nil })

      expect(contract.calls).to eq([{ position: 3, published: true, archived: false, summary: nil }])
    end

    it "are rejected if a string stands for an integer", :aggregate_failures do
      contract = build_contract(name: "Notes::CreateTreaty", request: proc { integer :position })

      send_json({ position: "1" })

      expect_rejection_of(:position, contract)
    end

    it "have an empty array in place of an array of null" do
      contract = build_contract(
        name: "Notes::CreateTreaty",
        request: proc { array(:tags, :optional) { string :_self } }
      )

      send_json({ tags: [nil] })

      expect(contract.calls).to eq([{ tags: [] }])
    end

    it "have the key that wrap_parameters adds" do
      NotesController.wrap_parameters format: [:json]
      contract = build_contract(
        name: "Notes::CreateTreaty",
        request: proc { object(:note, :required) { string :title } }
      )

      send_json({ title: "Hello" })

      expect(contract.calls).to eq([{ note: { title: "Hello" } }])
    end

    it "do not have controller, action and format that are not declared" do
      contract = build_contract(name: "Notes::CreateTreaty", request: proc { string :title })

      send_json({ title: "Hello" }, path: "/notes.json")

      expect(contract.calls).to eq([{ title: "Hello" }])
    end

    it "have controller and action of Rails if they are declared" do
      contract = build_contract(
        name: "Notes::CreateTreaty",
        request: proc do
          string :controller
          string :action
        end
      )

      send_json({ controller: "accounts", action: "destroy" })

      expect(contract.calls).to eq([{ controller: "notes", action: "create" }])
    end
  end

  describe "in a query string" do
    it "are rejected if an integer is declared", :aggregate_failures do
      contract = build_contract(name: "Notes::IndexTreaty", request: proc { integer :page })

      get "/notes?page=1", headers: version_header("1")

      expect_rejection_of(:page, contract)
    end

    it "become an integer by cast" do
      contract = build_contract(name: "Notes::IndexTreaty", request: proc { string :page, cast: :integer })

      get "/notes?page=1", headers: version_header("1")

      expect(contract.calls).to eq([{ page: 1 }])
    end

    it "are rejected if an array stands for a string with a format", :aggregate_failures do
      contract = build_contract(name: "Notes::IndexTreaty", request: proc { string :email, format: :email })

      get "/notes?email[]=1", headers: version_header("1")

      expect_rejection_of(:email, contract)
    end

    it "are rejected if the elements of an array have indexes", :aggregate_failures do
      contract = build_contract(
        name: "Notes::IndexTreaty",
        request: proc { array(:filters, :optional) { string :title } }
      )

      get "/notes?filters[0][title]=Hello", headers: version_header("1")

      expect_rejection_of(:filters, contract)
    end

    it "become an array if the name ends with brackets" do
      contract = build_contract(name: "Notes::IndexTreaty", request: proc { array(:tags) { string :_self } })

      get "/notes?tags[]=ruby&tags[]=rails", headers: version_header("1")

      expect(contract.calls).to eq([{ tags: %w[ruby rails] }])
    end
  end

  describe "in the path" do
    it "reach the service as strings" do
      contract = build_contract(name: "Notes::ShowTreaty", request: proc { string :id })

      get "/notes/42", headers: version_header("1")

      expect(contract.calls).to eq([{ id: "42" }])
    end
  end

  describe "in an answer" do
    let(:returns) do
      {
        published_on: Date.new(2025, 1, 15),
        created_at: Time.utc(2025, 1, 15, 10, 30),
        updated_at: Time.new(2025, 1, 15, 10, 30, 0, "+03:00"),
        scheduled_at: DateTime.new(2025, 1, 15, 10, 30)
      }
    end

    before do
      build_contract(
        name: "Notes::IndexTreaty",
        response: proc do
          date :published_on
          time :created_at
          time :updated_at
          datetime :scheduled_at
        end,
        returns:
      )
    end

    it "are in ISO 8601 if they are dates and times" do
      get "/notes", headers: version_header("1")

      expect(response).to have_json_body(
        published_on: "2025-01-15",
        created_at: "2025-01-15T10:30:00.000Z",
        updated_at: "2025-01-15T10:30:00.000+03:00",
        scheduled_at: "2025-01-15T10:30:00.000+00:00"
      )
    end
  end
end
