# frozen_string_literal: true

RSpec.describe "A side without attributes" do # rubocop:disable RSpec/DescribeClass
  let(:contract) { build_contract(request: proc {}, response: proc {}) }

  it "passes nothing to the service" do
    expect(contract.request({ admin: true })).to eq({})
  end

  it "returns nothing to the client, whatever the service returned", :aggregate_failures do
    expect(contract.respond({ password: "secret" })).to eq({})
    expect(contract.respond(nil)).to eq({})
  end
end
