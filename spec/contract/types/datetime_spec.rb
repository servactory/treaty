# frozen_string_literal: true

RSpec.describe "Datetime type" do # rubocop:disable RSpec/DescribeClass
  it_behaves_like "a type", :datetime

  it "takes a time with a zone, such as Time.current" do
    starts_at = Time.utc(2025, 1, 15, 10, 30).in_time_zone("Asia/Tokyo")
    contract = build_contract(response: proc { datetime :starts_at })

    expect(contract.respond({ starts_at: })).to eq(starts_at:)
  end
end
