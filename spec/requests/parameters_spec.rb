# frozen_string_literal: true

RSpec.describe "Values" do
  let(:app) { build_app { resources :notes, only: %i[index create] } }

  before do
    define_controller("NotesController") do
      treaty :index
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

    it "do not have controller, action and format that are not declared" do
      contract = build_contract(name: "Notes::CreateTreaty", request: proc { string :title })

      send_json({ title: "Hello" }, path: "/notes.json")

      expect(contract.calls).to eq([{ title: "Hello" }])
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
  end
end
