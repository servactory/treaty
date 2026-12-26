# frozen_string_literal: true

RSpec.describe "Declaration of blocks" do # rubocop:disable RSpec/DescribeClass
  it "allows a request and a response without attributes" do
    contract = build_contract(request: proc {}, response: proc {})

    expect { contract.call }.to change(contract, :called?).from(false).to(true)
  end
end
