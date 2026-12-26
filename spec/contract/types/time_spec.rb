# frozen_string_literal: true

RSpec.describe "Time type" do # rubocop:disable RSpec/DescribeClass
  it_behaves_like "a type", :time

  it "takes a time with a zone and keeps the zone" do
    contract = build_contract(
      request: proc { time :starts_at },
      response: proc { time :starts_at }
    )
    starts_at = Time.utc(2025, 1, 15, 10, 30).in_time_zone("Asia/Tokyo")

    result = contract.call(params: { starts_at: }, returns: { starts_at: })

    expect([contract.calls.last, result.data].map { |data| data[:starts_at].iso8601 })
      .to eq(["2025-01-15T19:30:00+09:00", "2025-01-15T19:30:00+09:00"])
  end
end
