# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Tools::Iso8601 do
  include_context "with different time zones"

  describe ".date" do
    %w[2025-01-15 20250115 2025-W03-3 2025-015 2025-01-15T01:30:00+09:00].each do |string|
      it "reads #{string.inspect}" do
        expect(described_class.date(string)).to eq(Date.new(2025, 1, 15))
      end
    end

    [
      "monday", "15 Jan 2025", "2025-01", "250115", "2024-02-30", "2025-01-15T25:00", "2025-01-15 +0300", "2025-01-15\n"
    ].each do |string|
      it "rejects #{string.inspect}" do
        expect { described_class.date(string) }.to raise_error(ArgumentError)
      end
    end
  end

  describe ".time" do
    {
      "2025-01-15T10:30:00Z" => "2025-01-15T10:30:00.00Z",
      "2025-01-15t10:30:00z" => "2025-01-15T10:30:00.00Z",
      "2025-01-15 10:30:00 UTC" => "2025-01-15T10:30:00.00Z",
      "2025-01-15 10:30:00 +0300" => "2025-01-15T10:30:00.00+03:00",
      "2025-01-15 10:30:00.25 -03:00" => "2025-01-15T10:30:00.25-03:00",
      "20250115T1030+09" => "2025-01-15T10:30:00.00+09:00",
      "2025-01-15T10:30:00,25" => "2025-01-15T10:30:00.25+05:30",
      "2025-01-15" => "2025-01-15T00:00:00.00+05:30",
      "2025-01-15T10:30:60Z" => "2025-01-15T10:31:00.00Z"
    }.each do |string, time|
      it "reads #{string.inspect} as #{time}" do
        result = described_class.time(string)

        expect([result.class, result.iso8601(2)]).to eq([Time, time])
      end
    end

    describe "without a date" do
      include ActiveSupport::Testing::TimeHelpers

      before { travel_to(Time.utc(2025, 1, 14, 20)) }

      after { travel_back }

      {
        "10:30" => "2025-01-15T10:30:00+05:30",
        "10:30 PM" => "2025-01-15T22:30:00+05:30",
        "12:05 am" => "2025-01-15T00:05:00+05:30",
        "10:30:15 -0300" => "2025-01-14T10:30:15-03:00"
      }.each do |string, time|
        it "is today where #{string.inspect} is" do
          expect(described_class.time(string).iso8601).to eq(time)
        end
      end
    end

    [
      "monday", "25:00", "10:60", "13:30 PM", "10:30\n", "2024-02-30T10:00:00", "2025-01-15T10:30:00+25:00",
      "2025-01-15 10:30:00  +0300", "2025-01-15 10:30:00 +03 00", "2025-01-15 10:30:00 Z"
    ].each do |string|
      it "rejects #{string.inspect}" do
        expect { described_class.time(string) }.to raise_error(ArgumentError)
      end
    end
  end

  describe ".datetime" do
    {
      "2025-01-15 10:30:00.25 +0300" => "2025-01-15T10:30:00.25+03:00",
      "2025-01-15T10:30:00" => "2025-01-15T10:30:00.00+05:30",
      "1500-01-15T10:30:00Z" => "1500-01-15T10:30:00.00+00:00"
    }.each do |string, datetime|
      it "reads #{string.inspect} as #{datetime}" do
        expect(described_class.datetime(string).iso8601(2)).to eq(datetime)
      end
    end

    ["10:30", "2025-01-15T10", "2024-02-30T10:00:00", "2025-01-15T10:30:00Z\n"].each do |string|
      it "rejects #{string.inspect}" do
        expect { described_class.datetime(string) }.to raise_error(ArgumentError)
      end
    end
  end

  it "names the whole string and the type in the error" do
    expect { described_class.time("2025-01-15 10:30:00 +3") }
      .to raise_error(ArgumentError, "Cannot convert '2025-01-15 10:30:00 +3' to time")
  end
end
