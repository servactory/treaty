# frozen_string_literal: true

RSpec.describe "Declaration of default" do # rubocop:disable RSpec/DescribeClass
  it "does not call a lambda until a request comes", :aggregate_failures do
    calls = 0
    contract = build_contract(
      request: proc { integer :page, :optional, default: -> { calls += 1 } }
    )

    expect(calls).to eq(0)
    expect(contract.request({ page: nil })).to eq(page: 1)
  end

  it "allows a constant of another type next to transform" do
    contract = build_contract(
      request: proc { string :tags, :optional, transform: ->(value:) { value.split(",") }, default: %w[ruby] }
    )

    expect([{ tags: "ruby,rails" }, { tags: nil }].map { |params| contract.request(params) })
      .to eq([{ tags: %w[ruby rails] }, { tags: %w[ruby] }])
  end
end
