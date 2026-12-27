# frozen_string_literal: true

RSpec.describe "The format option" do # rubocop:disable RSpec/DescribeClass
  include_context "with different time zones"

  describe "forms" do
    describe "format: name" do
      it_behaves_like "an option on every level", :string, { format: :email },
                      passes: { "ann@example.com" => "ann@example.com" }, rejects: ["ann"], entity: true
    end

    describe "format: { is: name }" do
      it_behaves_like "an option on every level", :string, { format: { is: :email } },
                      passes: { "ann@example.com" => "ann@example.com" }, rejects: ["ann"]
    end
  end

  wrong_offsets = [
    "2025-01-15 10:30:00  +0300", "2025-01-15 10:30:00 +03 00", "2025-01-15 10:30:00 +0300 ", "2025-01-15 +0300",
    "2025-01-15 10:30:00 0300", "2025-01-15 10:30:00 Z"
  ]

  formats = {
    uuid: {
      accepted: %w[550e8400-e29b-41d4-a716-446655440000 550E8400-E29B-41D4-A716-446655440000],
      rejected: %w[550e8400e29b41d4a716446655440000]
    },
    email: {
      accepted: %w[ann@example.com a@b],
      rejected: %w[ann.example.com]
    },
    password: {
      accepted: %w[Passw0rd Passw0rdPassw0rd],
      rejected: ["Passw0r", "Passw0rdPassw0rd1", "passw0rd", "PASSW0RD", "Password", " " * 8]
    },
    date: {
      accepted: [
        "2025-01-15", "20250115", "2025-W03-3", "2025-015", "2025-01-15T10:30:00Z", "2025-01-15 10:30:00 +0300",
        "2025-01-15 10:30:00.25 -0300"
      ],
      rejected: [
        "2024-02-30", "soon", "monday", "10", "01/02/2025", "15/01/2025", "15 Jan 2025", "2025-01-15 lorem",
        "2025-01", "--0115", "-W03-3", "250115", *wrong_offsets
      ]
    },
    datetime: {
      accepted: [
        "2025-01-15T10:30:00Z",
        "2025-01-15 10:30:00",
        "2025-01-15 10:30:00 UTC",
        "2025-01-15 10:30:00 +0300",
        "2025-01-15 10:30:00 +03:00",
        "2025-01-15 10:30:00 +03",
        "2025-01-15 10:30:00.25 -0300",
        "2025-01-15T10:30:00.123456+03:00",
        "20250115T103000",
        "20250115T1030+0300",
        "2025-01-15"
      ],
      rejected: [
        "2025-02-30T10:30:00Z", "soon", "10", "10:30", "15 Jan 2025 10:30", "2025-01-15T10:30:00Z lorem",
        "--0115T10:30:00", "250115T103000", *wrong_offsets
      ]
    },
    time: {
      accepted: [
        "10:30", "14:30", "10:30:00", "10:30 AM", "10:30 +0900", "10:30:15.25 -0300", "2025-01-15T10:30:00Z",
        "2025-01-15 10:30:00 +0300", "2025-01-15 10:30:00.25 -0300"
      ],
      rejected: [
        "soon", "10", "25:00", "10:60", "10:30 lorem", "10:30  +0900", "10:30 +09 00", "10:30 +0900 ", "10:30 0900",
        "10:30 Z", *wrong_offsets
      ]
    },
    duration: {
      accepted: %w[P1W PT1H30M],
      rejected: ["1 day"]
    },
    boolean: {
      accepted: %w[true TRUE True false FALSE False 1 0],
      rejected: %w[yes 2]
    }
  }

  formats.each do |format, values|
    describe format.to_s do
      it_behaves_like "an option on every level", :string, { format: },
                      passes: values[:accepted].to_h { |value| [value, value] }, rejects: values[:rejected],
                      levels: %i[root]
    end

    describe "#{format} with a line break after the value and with a space in place of it" do
      it_behaves_like "an option on every level", :string, { format: },
                      rejects: ["#{values[:accepted].first}\n", " "], levels: %i[root]
    end

    describe "#{format} of an optional attribute" do
      it_behaves_like "an option on every level", :string, { format:, required: false },
                      passes: { nil => nil, "" => "" }, levels: %i[root]
    end
  end

  describe "of dates and times" do
    def accepts?(options, value)
      build_contract(request: proc { string :field, **options }).request({ field: value })
      true
    rescue Treaty::Exceptions::Validation
      false
    end

    strings = formats.values_at(:date, :datetime, :time).flat_map(&:values).flatten.uniq

    strings.product(%i[date datetime time]).each do |string, type|
      it "agrees with cast about #{string.inspect} as #{type}" do
        expect(accepts?({ format: type }, string)).to be(accepts?({ cast: type }, string))
      end
    end
  end

  it "reads a duration in a process without an application" do
    output = run_ruby(<<~RUBY)
      require "rails"
      require "treaty"

      class TestTreaty < Treaty::Action::Base
        version 1 do
          request { string :period, format: :duration }
          response(200) { string :period }
          delegate_to ->(params:) { params }
        end
      end

      puts TestTreaty.call!(version: "1", params: { period: "P1D" }).data[:period]
    RUBY

    expect(output).to eq("P1D\n")
  end
end
