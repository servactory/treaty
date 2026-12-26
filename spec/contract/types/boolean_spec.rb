# frozen_string_literal: true

RSpec.describe "Boolean type" do # rubocop:disable RSpec/DescribeClass
  it_behaves_like "a type", :boolean

  it "takes false for a required attribute as a value" do
    contract = build_contract(
      request: proc { boolean :published, :required },
      response: proc { boolean :published, :required }
    )

    result = contract.call(params: { published: false }, returns: { published: false })

    expect([contract.calls, result.data]).to eq([[{ published: false }], { published: false }])
  end
end
