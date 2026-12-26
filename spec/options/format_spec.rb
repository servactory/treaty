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
      rejected: %w[Passw0r Passw0rdPassw0rd1 passw0rd PASSW0RD Password]
    },
    date: {
      accepted: %w[2025-01-15 20250115 2025-W03-3 2025-015],
      rejected: %w[2024-02-30 soon]
    },
    datetime: {
      accepted: [
        "2025-01-15T10:30:00Z",
        "2025-01-15 10:30:00",
        "2025-01-15 10:30:00 UTC",
        "2025-01-15T10:30:00.123456+03:00"
      ],
      rejected: %w[2025-02-30T10:30:00Z soon]
    },
    time: {
      accepted: ["10:30", "10:30:00", "10:30 AM"],
      rejected: %w[soon]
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

    describe "#{format} of an optional attribute" do
      it_behaves_like "an option on every level", :string, { format:, required: false },
                      passes: { nil => nil, "" => "" }, levels: %i[root]
    end
  end
end
