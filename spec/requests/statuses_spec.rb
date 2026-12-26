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
end
