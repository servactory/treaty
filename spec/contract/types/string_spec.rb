# frozen_string_literal: true

RSpec.describe "String type" do # rubocop:disable RSpec/DescribeClass
  it_behaves_like "a type", :string

  it "takes a space for a required attribute as a value" do
    contract = build_contract(
      request: proc { string :title, :required },
      response: proc { string :title, :required }
    )

    result = contract.call(params: { title: " " }, returns: { title: " " })

    expect([contract.calls, result.data]).to eq([[{ title: " " }], { title: " " }])
  end

  it "rejects an uploaded file" do
    contract = build_contract(request: proc { string :avatar })
    file = ActionDispatch::Http::UploadedFile.new(tempfile: StringIO.new("content"), filename: "avatar.png")

    expect(contract).to reject_request({ avatar: file }).naming(:avatar)
  end
end
