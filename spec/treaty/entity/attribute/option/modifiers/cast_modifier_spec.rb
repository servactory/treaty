# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Modifiers::CastModifier do
  subject(:modifier) do
    described_class.new(
      attribute_name: :test_attribute,
      attribute_path: "test_attribute",
      attribute_type:,
      option_schema:
    )
  end

  describe "#value_key" do
    let(:attribute_type) { :string }
    let(:option_schema) { { to: :integer, message: nil } }

    it "returns :to instead of :is" do
      expect(modifier.send(:value_key)).to eq(:to)
    end
  end

  describe "#validate_schema!" do
    context "when cast target is a valid symbol" do
      let(:attribute_type) { :string }
      let(:option_schema) { { to: :integer, message: nil } }

      it "accepts it" do
        expect { modifier.validate_schema! }.not_to raise_error
      end
    end

    context "when cast target is not a Symbol" do
      let(:attribute_type) { :string }
      let(:option_schema) { { to: "integer", message: nil } }

      it "raises Definition", :aggregate_failures do
        expect { modifier.validate_schema! }.to(
          raise_error(Treaty::Exceptions::Definition) do |exception|
            expect(exception.message).to eq(
              "Option 'cast' for attribute 'test_attribute' must be a Symbol. Got: String"
            )
          end
        )
      end
    end

    context "when source type does not support casting (array)" do
      let(:attribute_type) { :array }
      let(:option_schema) { { to: :string, message: nil } }

      it "raises Definition", :aggregate_failures do
        expect { modifier.validate_schema! }.to(
          raise_error(Treaty::Exceptions::Definition) do |exception|
            expect(exception.message).to include("cannot be used with type 'array'")
            expect(exception.message).to include("integer, string, boolean, date, time, datetime")
          end
        )
      end
    end

    context "when source type does not support casting (object)" do
      let(:attribute_type) { :object }
      let(:option_schema) { { to: :string, message: nil } }

      it "raises Definition", :aggregate_failures do
        expect { modifier.validate_schema! }.to(
          raise_error(Treaty::Exceptions::Definition) do |exception|
            expect(exception.message).to include("cannot be used with type 'object'")
          end
        )
      end
    end

    context "when target type is not supported" do
      let(:attribute_type) { :string }
      let(:option_schema) { { to: :array, message: nil } }

      it "raises Definition", :aggregate_failures do
        expect { modifier.validate_schema! }.to(
          raise_error(Treaty::Exceptions::Definition) do |exception|
            expect(exception.message).to include("cannot cast to 'array'")
            expect(exception.message).to include("integer, string, boolean, date, time, datetime")
          end
        )
      end
    end

    context "when conversion is not supported (boolean to datetime)" do
      let(:attribute_type) { :boolean }
      let(:option_schema) { { to: :datetime, message: nil } }

      it "raises Definition", :aggregate_failures do
        expect { modifier.validate_schema! }.to(
          raise_error(Treaty::Exceptions::Definition) do |exception|
            expect(exception.message).to include("does not support conversion from 'boolean' to 'datetime'")
          end
        )
      end
    end
  end

  describe "#transform_value" do
    context "when value is nil" do
      let(:attribute_type) { :string }
      let(:option_schema) { { to: :integer, message: nil } }

      it "returns nil without casting" do
        result = modifier.transform_value(nil, build_scope)
        expect(result).to be_nil
      end
    end

    context "when casting integer to string" do
      let(:attribute_type) { :integer }
      let(:option_schema) { { to: :string, message: nil } }

      it "converts integer to string" do
        result = modifier.transform_value(42, build_scope)
        expect(result).to eq("42")
      end
    end

    context "when casting integer to boolean" do
      let(:attribute_type) { :integer }
      let(:option_schema) { { to: :boolean, message: nil } }

      it "converts 0 to false" do
        result = modifier.transform_value(0, build_scope)
        expect(result).to be(false)
      end

      it "converts non-zero to true" do
        result = modifier.transform_value(42, build_scope)
        expect(result).to be(true)
      end

      it "converts negative number to true" do
        result = modifier.transform_value(-5, build_scope)
        expect(result).to be(true)
      end
    end

    context "when casting integer to datetime" do
      let(:attribute_type) { :integer }
      let(:option_schema) { { to: :datetime, message: nil } }

      it "converts Unix timestamp to DateTime", :aggregate_failures do
        timestamp = 1_705_320_600 # 2024-01-15 10:30:00 UTC
        result = modifier.transform_value(timestamp, build_scope)
        expect(result).to be_a(DateTime)
        expect(result.to_i).to eq(timestamp)
      end
    end

    context "when casting integer to integer (same type)" do
      let(:attribute_type) { :integer }
      let(:option_schema) { { to: :integer, message: nil } }

      it "returns the same value" do
        result = modifier.transform_value(42, build_scope)
        expect(result).to eq(42)
      end
    end

    context "when casting string to integer" do
      let(:attribute_type) { :string }
      let(:option_schema) { { to: :integer, message: nil } }

      it "converts valid string to integer" do
        result = modifier.transform_value("42", build_scope)
        expect(result).to eq(42)
      end

      it "raises error for invalid string", :aggregate_failures do
        expect { modifier.transform_value("not a number", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("Cast failed for attribute 'test_attribute'")
            expect(exception.message).to include("from 'string' to 'integer'")
          end
        )
      end
    end

    context "when casting string to boolean" do
      let(:attribute_type) { :string }
      let(:option_schema) { { to: :boolean, message: nil } }

      it "converts 'true' to true" do
        expect(modifier.transform_value("true", build_scope)).to be(true)
      end

      it "converts 'false' to false" do
        expect(modifier.transform_value("false", build_scope)).to be(false)
      end

      it "converts '1' to true" do
        expect(modifier.transform_value("1", build_scope)).to be(true)
      end

      it "converts '0' to false" do
        expect(modifier.transform_value("0", build_scope)).to be(false)
      end

      it "converts 'yes' to true" do
        expect(modifier.transform_value("yes", build_scope)).to be(true)
      end

      it "converts 'no' to false" do
        expect(modifier.transform_value("no", build_scope)).to be(false)
      end

      it "converts 'on' to true" do
        expect(modifier.transform_value("on", build_scope)).to be(true)
      end

      it "converts 'off' to false" do
        expect(modifier.transform_value("off", build_scope)).to be(false)
      end

      it "is case-insensitive", :aggregate_failures do
        expect(modifier.transform_value("TRUE", build_scope)).to be(true)
        expect(modifier.transform_value("False", build_scope)).to be(false)
      end

      it "raises error for invalid boolean string", :aggregate_failures do
        expect { modifier.transform_value("maybe", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to eq("Cast failed for attribute 'test_attribute' from 'string' to 'boolean'")
            expect(exception.cause).to have_attributes(message: "Cannot convert 'maybe' to boolean")
          end
        )
      end
    end

    context "when casting string to datetime" do
      let(:attribute_type) { :string }
      let(:option_schema) { { to: :datetime, message: nil } }

      it "converts ISO8601 string to DateTime" do
        result = modifier.transform_value("2024-01-15T10:30:00Z", build_scope)
        expect(result).to an_instance_of(DateTime).and(eq(DateTime.new(2024, 1, 15, 10, 30, 0)))
      end

      it "converts a string with a space in place of T to DateTime" do
        result = modifier.transform_value("2024-01-15 10:30:00", build_scope)
        expect(result).to an_instance_of(DateTime).and(eq(DateTime.new(2024, 1, 15, 10, 30, 0)))
      end

      it "raises error for invalid date string", :aggregate_failures do
        expect { modifier.transform_value("not a date", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("Cast failed")
          end
        )
      end
    end

    context "when casting string to string (same type)" do
      let(:attribute_type) { :string }
      let(:option_schema) { { to: :string, message: nil } }

      it "returns the same value" do
        result = modifier.transform_value("hello", build_scope)
        expect(result).to eq("hello")
      end
    end

    context "when casting boolean to string" do
      let(:attribute_type) { :boolean }
      let(:option_schema) { { to: :string, message: nil } }

      it "converts true to 'true'" do
        result = modifier.transform_value(true, build_scope)
        expect(result).to eq("true")
      end

      it "converts false to 'false'" do
        result = modifier.transform_value(false, build_scope)
        expect(result).to eq("false")
      end
    end

    context "when casting boolean to integer" do
      let(:attribute_type) { :boolean }
      let(:option_schema) { { to: :integer, message: nil } }

      it "converts true to 1" do
        result = modifier.transform_value(true, build_scope)
        expect(result).to eq(1)
      end

      it "converts false to 0" do
        result = modifier.transform_value(false, build_scope)
        expect(result).to eq(0)
      end
    end

    context "when casting boolean to boolean (same type)" do
      let(:attribute_type) { :boolean }
      let(:option_schema) { { to: :boolean, message: nil } }

      it "returns the same value" do
        result = modifier.transform_value(true, build_scope)
        expect(result).to be(true)
      end
    end

    context "when casting datetime to string" do
      let(:attribute_type) { :datetime }
      let(:option_schema) { { to: :string, message: nil } }

      it "converts DateTime to ISO8601 string" do
        datetime = DateTime.new(2024, 2, 21, 0, 0, 0)
        result = modifier.transform_value(datetime, build_scope)
        expect(result).to be_a(String).and(eq("2024-02-21T00:00:00+00:00"))
      end

      it "converts Time to ISO8601 string" do
        time = Time.utc(2024, 2, 21, 0, 0, 0)
        result = modifier.transform_value(time, build_scope)
        expect(result).to be_a(String).and(eq("2024-02-21T00:00:00Z"))
      end
    end

    context "when casting datetime to integer" do
      let(:attribute_type) { :datetime }
      let(:option_schema) { { to: :integer, message: nil } }

      it "converts DateTime to Unix timestamp", :aggregate_failures do
        datetime = Time.utc(2024, 2, 21, 0, 0, 0)
        result = modifier.transform_value(datetime, build_scope)
        expect(result).to be_an(Integer)
        expect(result).to eq(datetime.to_i)
      end
    end

    context "when casting datetime to datetime (same type)" do
      let(:attribute_type) { :datetime }
      let(:option_schema) { { to: :datetime, message: nil } }

      it "returns the same value" do
        datetime = Time.current
        result = modifier.transform_value(datetime, build_scope)
        expect(result).to eq(datetime)
      end
    end

    context "when custom error message is provided" do
      let(:attribute_type) { :string }
      let(:option_schema) do
        {
          to: :integer,
          message: "Custom cast error message"
        }
      end

      it "uses the custom message when conversion fails" do
        expect { modifier.transform_value("not a number", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation, "Custom cast error message")
        )
      end
    end
  end

  describe "in a contract" do
    include_context "with different time zones"

    describe "forms" do
      describe "cast: type" do
        it_behaves_like "an option on every level", :string, { cast: :integer },
                        passes: { "42" => 42 }, rejects: ["not a number"], entity: true
      end

      describe "cast: { to: type }" do
        it_behaves_like "an option on every level", :string, { cast: { to: :integer } },
                        passes: { "42" => 42 }, rejects: ["not a number"]
      end
    end

    tokyo_time = Time.new(2025, 1, 15, 1, 30, 0, "+09:00")
    tokyo_datetime = DateTime.new(2025, 1, 15, 1, 30, 0, "+09:00")
    tokyo_time_with_zone = Time.utc(2025, 1, 15, 16, 30).in_time_zone("Asia/Tokyo")

    {
      %i[string string] => { " Hello " => " Hello " },
      %i[string integer] => {
        "42" => 42,
        "-5" => -5,
        "+5" => 5,
        " 42 " => 42,
        "010" => 10,
        "08" => 8
      },
      %i[string boolean] => {
        **%w[true TRUE True 1 yes YES Yes on ON On].to_h { |value| [value, true] },
        **%w[false FALSE False 0 no NO No off OFF Off].to_h { |value| [value, false] },
        " yes " => true
      },
      %i[string date] => {
        "2025-01-15" => Date.new(2025, 1, 15),
        "20250115" => Date.new(2025, 1, 15),
        "2025-W03-3" => Date.new(2025, 1, 15),
        "2025-015" => Date.new(2025, 1, 15),
        "2025-01-15T01:30:00+09:00" => Date.new(2025, 1, 15),
        "2025-01-15 01:30:00 +0900" => Date.new(2025, 1, 15),
        "2025-01-15 22:30:00.25 -0300" => Date.new(2025, 1, 15)
      },
      %i[string time] => {
        "2025-01-15T10:30:00Z" => Time.utc(2025, 1, 15, 10, 30),
        "2025-01-15T19:30:00+09:00" => Time.utc(2025, 1, 15, 10, 30),
        "2025-01-15 10:30:00Z" => Time.utc(2025, 1, 15, 10, 30),
        "2025-01-15 10:30:00 UTC" => Time.utc(2025, 1, 15, 10, 30),
        "2025-01-15t10:30:00z" => Time.utc(2025, 1, 15, 10, 30),
        "2025-01-15 13:30:00 +0300" => Time.utc(2025, 1, 15, 10, 30),
        "2025-01-15 13:30:00.25 +0300" => Time.utc(2025, 1, 15, 10, 30, 0.25),
        "2025-01-15 07:30:00 -0300" => Time.utc(2025, 1, 15, 10, 30),
        "20250115T103000Z" => Time.utc(2025, 1, 15, 10, 30),
        "20250115T1930+0900" => Time.utc(2025, 1, 15, 10, 30),
        "2025-01-15T16:00:00.25" => Time.utc(2025, 1, 15, 10, 30, 0.25),
        "2025-01-15 16:00" => Time.utc(2025, 1, 15, 10, 30),
        "20250115T160000" => Time.utc(2025, 1, 15, 10, 30),
        "2025-01-15" => Time.utc(2025, 1, 14, 18, 30)
      },
      %i[string datetime] => {
        "2025-01-15T10:30:00Z" => DateTime.new(2025, 1, 15, 10, 30),
        "2025-01-15T19:30:00+09:00" => DateTime.new(2025, 1, 15, 10, 30),
        "2025-01-15 10:30:00Z" => DateTime.new(2025, 1, 15, 10, 30),
        "2025-01-15 10:30:00 UTC" => DateTime.new(2025, 1, 15, 10, 30),
        "2025-01-15 13:30:00 +0300" => DateTime.new(2025, 1, 15, 10, 30),
        "2025-01-15 13:30:00.25 +0300" => DateTime.new(2025, 1, 15, 10, 30, 0.25r),
        "2025-01-15 07:30:00 -0300" => DateTime.new(2025, 1, 15, 10, 30),
        "20250115T103000Z" => DateTime.new(2025, 1, 15, 10, 30),
        "20250115T1930+0900" => DateTime.new(2025, 1, 15, 10, 30),
        "2025-01-15T16:00:00.25" => DateTime.new(2025, 1, 15, 10, 30, 0.25r),
        "2025-01-15 16:00" => DateTime.new(2025, 1, 15, 10, 30),
        "20250115T160000" => DateTime.new(2025, 1, 15, 10, 30),
        "2025-01-15" => DateTime.new(2025, 1, 14, 18, 30)
      },
      %i[integer string] => { 42 => "42" },
      %i[integer integer] => { 42 => 42 },
      %i[integer boolean] => { 1 => true, 0 => false },
      %i[integer date] => { 1_736_881_200 => Date.new(2025, 1, 15) },
      %i[integer time] => { 1_736_937_000 => Time.utc(2025, 1, 15, 10, 30) },
      %i[integer datetime] => { 1_736_937_000 => DateTime.new(2025, 1, 15, 10, 30) },
      %i[boolean string] => { true => "true", false => "false" },
      %i[boolean integer] => { true => 1, false => 0 },
      %i[boolean boolean] => { true => true, false => false },
      %i[date string] => { Date.new(2025, 1, 15) => "2025-01-15" },
      %i[date integer] => { Date.new(2025, 1, 15) => 1_736_879_400 },
      %i[date date] => { Date.new(2025, 1, 15) => Date.new(2025, 1, 15) },
      %i[date time] => { Date.new(2025, 1, 15) => Time.utc(2025, 1, 14, 18, 30) },
      %i[date datetime] => { Date.new(2025, 1, 15) => DateTime.new(2025, 1, 14, 18, 30) },
      %i[time string] => {
        tokyo_time => "2025-01-15T01:30:00+09:00",
        tokyo_time_with_zone => "2025-01-16T01:30:00+09:00"
      },
      %i[time integer] => { tokyo_time => 1_736_872_200 },
      %i[time date] => { tokyo_time => Date.new(2025, 1, 15), tokyo_time_with_zone => Date.new(2025, 1, 16) },
      %i[time time] => {
        tokyo_time => Time.utc(2025, 1, 14, 16, 30),
        tokyo_time_with_zone => Time.utc(2025, 1, 15, 16, 30)
      },
      %i[time datetime] => {
        tokyo_time => DateTime.new(2025, 1, 14, 16, 30),
        tokyo_time_with_zone => DateTime.new(2025, 1, 15, 16, 30)
      },
      %i[datetime string] => { tokyo_datetime => "2025-01-15T01:30:00+09:00" },
      %i[datetime integer] => { tokyo_datetime => 1_736_872_200 },
      %i[datetime date] => { tokyo_datetime => Date.new(2025, 1, 15) },
      %i[datetime time] => {
        tokyo_datetime => Time.utc(2025, 1, 14, 16, 30),
        tokyo_time_with_zone => Time.utc(2025, 1, 15, 16, 30)
      },
      %i[datetime datetime] => {
        tokyo_datetime => DateTime.new(2025, 1, 14, 16, 30),
        tokyo_time_with_zone => DateTime.new(2025, 1, 15, 16, 30)
      }
    }.each do |(from, to), values|
      describe "from #{from} to #{to}" do
        let(:declaration) { proc { attribute(:field, from, cast: to) } }

        values.each do |sent, received|
          it "gives the service #{received.inspect}, #{received.class}, for #{sent.inspect}" do
            expect(build_contract(request: declaration).request({ field: sent }))
              .to match(field: an_instance_of(received.class).and(eq(received)))
          end

          it "gives the client #{received.inspect}, #{received.class}, for #{sent.inspect}" do
            expect(build_contract(response: declaration).respond({ field: sent }))
              .to match(field: an_instance_of(received.class).and(eq(received)))
          end
        end
      end
    end

    offsets_after_space = {
      "2025-01-15 10:30:00 +0300" => "2025-01-15T10:30:00.00+03:00",
      "2025-01-15 10:30:00 +03:00" => "2025-01-15T10:30:00.00+03:00",
      "2025-01-15 10:30:00 +03" => "2025-01-15T10:30:00.00+03:00",
      "2025-01-15 10:30:00.25 +0300" => "2025-01-15T10:30:00.25+03:00",
      "2025-01-15 10:30:00 -0300" => "2025-01-15T10:30:00.00-03:00",
      "20250115T103000 -0300" => "2025-01-15T10:30:00.00-03:00"
    }

    %i[time datetime].each do |to|
      {
        string: "2025-01-15T01:30:00+09:00",
        time: tokyo_time,
        datetime: tokyo_datetime
      }.each do |from, value|
        it "keeps the offset of a value from #{from} to #{to}" do
          contract = build_contract(request: proc { attribute(:field, from, cast: to) })

          expect(contract.request({ field: value })[:field].iso8601).to eq("2025-01-15T01:30:00+09:00")
        end
      end

      %i[time datetime].each do |from|
        it "keeps the offset of a time with a zone from #{from} to #{to}" do
          contract = build_contract(request: proc { attribute(:field, from, cast: to) })
          value = Time.utc(2025, 1, 15, 16, 30).in_time_zone("Asia/Tokyo")

          expect(contract.request({ field: value })[:field].iso8601).to eq("2025-01-16T01:30:00+09:00")
        end
      end

      {
        string: ["2025-01-15T10:30:00", "2025-01-15T10:30:00+05:30"],
        integer: [1_736_937_000, "2025-01-15T16:00:00+05:30"],
        date: [Date.new(2025, 1, 15), "2025-01-15T00:00:00+05:30"]
      }.each do |from, (value, received)|
        it "gives a value without an offset the one of Time.zone from #{from} to #{to}" do
          contract = build_contract(request: proc { attribute(:field, from, cast: to) })

          expect(contract.request({ field: value })[:field].iso8601).to eq(received)
        end
      end

      offsets_after_space.each do |sent, received|
        it "keeps the offset after a space in #{sent.inspect}, to #{to}" do
          contract = build_contract(request: proc { attribute(:field, :string, cast: to) })

          expect(contract.request({ field: sent })[:field].iso8601(2)).to eq(received)
        end
      end

      {
        "Time" => Time.new(2025, 1, 15, 10, 30, 0, "+03:00"),
        "ActiveSupport::TimeWithZone" => Time.utc(2025, 1, 15, 10, 30).in_time_zone("America/Sao_Paulo")
      }.each do |name, value|
        it "reads the same moment with the same offset from `to_s` of #{name}, to #{to}" do
          contract = build_contract(request: proc { attribute(:field, :string, cast: to) })

          expect(contract.request({ field: value.to_s })[:field].iso8601).to eq(value.iso8601)
        end
      end

      it "reads the leap second as the start of the next minute, to #{to}" do
        contract = build_contract(request: proc { attribute(:field, :string, cast: to) })

        expect(contract.request({ field: "2025-01-15T10:30:60Z" })[:field].iso8601).to start_with("2025-01-15T10:31:00")
      end

      { string: "1500-01-15", date: Date.new(1500, 1, 15) }.each do |from, value|
        it "keeps the year, the month and the day before the calendar changed in 1582, from #{from} to #{to}" do
          contract = build_contract(request: proc { attribute(:field, from, cast: to) })

          expect(contract.request({ field: value })[:field].iso8601).to start_with("1500-01-15T00:00:00")
        end
      end
    end

    wrong_offsets = [
      "2025-01-15 10:30:00  +0300", "2025-01-15 10:30:00 +03 00", "2025-01-15 10:30:00 +0300 ", "2025-01-15 +0300",
      "2025-01-15 10:30:00 0300", "2025-01-15 10:30:00 Z", "2025-01-15 10:30:00\t+0300", "2025-01-15 10:30:00UTC",
      "2025-01-15 10:30:00 UTC+0300"
    ]

    {
      integer: ["ten", "0x1F", "0b1", "0d10", "1_000", "1.5", "4 2"],
      date: [
        "10", "monday", "15 Jan 2025", "01/02/2025", "2025-01-15 lorem", "2024-02-30", "2025-01", "2025-01-15T25:00",
        "--0115", "-W03-3", "250115", "2025-01-15\n", *wrong_offsets
      ],
      time: [
        "10", "monday", "15 Jan 2025", "2024-02-30", "2024-02-30T10:00:00", "25:00", "10:60", "13:30 PM", "--0115",
        "250115", "2025-01-15T10:30:00+25:00", "10:30\n", *wrong_offsets, "10:30  +0900", "10:30 +09 00",
        "10:30 +0900 ", "10:30 0900", "10:30 Z"
      ],
      datetime: [
        "10", "10:30", "monday", "15 Jan 2025", "2024-02-30", "2024-02-30T10:00:00", "2025-01-15T10", "--0115",
        "-W03-3", "250115", "2025-01-15T10:30:00+25:00", "2025-01-15T10:30:00Z\n", *wrong_offsets
      ]
    }.each do |to, strings|
      describe "from a string that is not written as #{to}" do
        it_behaves_like "an option on every level", :string, { cast: to }, rejects: strings, levels: %i[root]
      end
    end

    describe "from a time without a date" do
      include ActiveSupport::Testing::TimeHelpers

      let(:contract) { build_contract(request: proc { string :starts_at, cast: :time }) }

      after { travel_back }

      { "10:30" => "10:30:00", "10:30:15" => "10:30:15", "10:30 PM" => "22:30:00", "12:05 am" => "00:05:00" }
        .each do |sent, received|
          it "gives today in Time.zone for #{sent}" do
            travel_to(Time.utc(2025, 1, 14, 20))

            expect(contract.request({ starts_at: sent })[:starts_at].iso8601).to eq("2025-01-15T#{received}+05:30")
          end
        end

      {
        "10:30+09:00" => "2025-01-15T10:30:00+09:00",
        "10:30 +0900" => "2025-01-15T10:30:00+09:00",
        "10:30:15.25 -0300" => "2025-01-14T10:30:15-03:00"
      }.each do |sent, received|
        it "gives today where the offset of #{sent} is" do
          travel_to(Time.utc(2025, 1, 14, 16))

          expect(contract.request({ starts_at: sent })[:starts_at].iso8601).to eq(received)
        end
      end
    end

    describe "with a string that is neither true nor false" do
      it_behaves_like "an option on every level", :string, { cast: :boolean }, rejects: ["maybe"], levels: %i[root]
    end

    describe "with null" do
      it_behaves_like "an option on every level", :integer, { cast: :string, required: false }, passes: { nil => nil }
      it_behaves_like "an option on every level", :boolean, { cast: :integer, required: false },
                      passes: { nil => nil }, levels: %i[root]
    end

    describe "with an empty string" do
      %i[integer boolean date time datetime].each do |to|
        describe "to #{to}" do
          it_behaves_like "an option on every level", :string, { cast: to, required: false },
                          passes: { "" => nil }, levels: %i[root]
        end
      end

      describe "to string" do
        it_behaves_like "an option on every level", :string, { cast: :string, required: false },
                        passes: { "" => "" }, levels: %i[root]
      end

      describe "in place of an integer" do
        it_behaves_like "an option on every level", :integer, { cast: :boolean, required: false },
                        rejects: [""], message: "must be an Integer, got String", levels: %i[root]
      end
    end

    describe "of a value that cannot be converted" do
      [
        [:integer, "1_000", ArgumentError, "Cannot convert '1_000' to integer"],
        [:integer, "ten", ArgumentError, 'invalid value for Integer(): "ten"'],
        [:boolean, "maybe", ArgumentError, "Cannot convert 'maybe' to boolean"],
        [:date, "monday", ArgumentError, "Cannot convert 'monday' to date"],
        [:date, "2024-02-30", Date::Error, "invalid date"],
        [:time, "monday", ArgumentError, "Cannot convert 'monday' to time"],
        [:time, "2024-02-30", Date::Error, "invalid date"],
        [:datetime, "monday", ArgumentError, "Cannot convert 'monday' to datetime"],
        [:datetime, "2024-02-30", Date::Error, "invalid date"]
      ].each do |to, value, cause, text|
        it "hides #{value.inspect} and the cause from the client, to #{to}" do
          contract = build_contract(request: proc { string :field, cast: to })

          expect { contract.request({ field: value }) }
            .to raise_with_status(
              Treaty::Exceptions::Validation, 422, "Cast failed for attribute 'field' from 'string' to '#{to}'"
            ).caused_by(cause, text)
        end
      end
    end

    describe "of a value whose own method raises" do
      it "rejects the request and keeps the error as the cause", :aggregate_failures do
        error = RuntimeError.new("Calendar is closed")
        broken = Class.new(Date) { define_method(:iso8601) { raise error } }.new(2025, 1, 15)
        contract = build_contract(request: proc { time :starts_at, transform: ->(**) { broken }, cast: :string })

        expect { contract.request({ starts_at: Time.utc(2025, 1, 15, 10, 30) }) }.to raise_error(
          an_instance_of(Treaty::Exceptions::Validation).and(having_attributes(cause: equal(error)))
        )
        expect(contract).not_to be_called
      end
    end

    describe "of an object of a service whose `==` fails" do
      let(:contract) { build_contract(response: proc { string :age, cast: :integer }) }

      def respond_with(error)
        contract.respond({ age: Class.new { define_method(:==) { |_other| raise error } }.new })
      end

      def raise_breakdown(error)
        text = "TestTreaty, version 1: Checking the data raised #{error}"

        raise_with_status(Treaty::Exceptions::Execution, 500, text)
      end

      it "is a breakdown if the exception has a status" do
        expect { respond_with(ActiveRecord::RecordNotFound.new("No age")) }
          .to raise_breakdown("ActiveRecord::RecordNotFound (No age)").without_cause.raised_in(__FILE__)
      end

      it "is a breakdown if the exception has no status" do
        expect { respond_with(RuntimeError.new("No age")) }
          .to raise_breakdown("RuntimeError (No age)").caused_by(RuntimeError, "No age").raised_in(__FILE__)
      end
    end

    describe "of an object that `transform:` returned and whose `is_a?` fails" do
      it "is a breakdown" do
        value = Class.new { def is_a?(_class) = raise("No class") }.new
        contract = build_contract(response: proc { string :age, transform: ->(**) { value }, cast: :integer })

        expect { contract.respond({ age: "7" }) }
          .to raise_with_status(
            Treaty::Exceptions::Execution, 500,
            "TestTreaty, version 1: Checking the data raised RuntimeError (No class)"
          ).caused_by(RuntimeError, "No class").raised_in(__FILE__)
      end
    end

    describe "of a number that is not an integer and cannot become one" do
      it "is a wrong response" do
        contract = build_contract(response: proc { string :age, transform: ->(**) { Float::NAN }, cast: :integer })

        expect { contract.respond({ age: "7" }) }.to raise_with_status(
          Treaty::Exceptions::Execution,
          500,
          "TestTreaty, version 1, response: Cast failed for attribute 'age' from 'string' to 'integer'. " \
          "FloatDomainError (NaN)"
        ).caused_by(FloatDomainError, "NaN")
      end
    end

    describe "of a date whose own method fails" do
      failures = ["an exception that has a status", "fail! of Servactory", "any other exception"]

      def fail_with(failure)
        case failure
        when "an exception that has a status" then raise ActiveRecord::RecordNotFound, "No calendar"
        when "fail! of Servactory" then calendar_service.call!
        else raise "Calendar is closed"
        end
      end

      def calendar_service
        Class.new(ApplicationService::Base) do
          make :run
          define_method(:run) { fail!(message: "Calendar is closed") }
        end
      end

      def build_date(failure = nil, &iso8601)
        iso8601 ||= -> { fail_with(failure) }

        Class.new(Date) { define_method(:iso8601) { iso8601.call } }.new(2025, 1, 15)
      end

      def respond_with(day)
        build_contract(response: proc { date :day, cast: { to: :string, message: "Wrong day" } }).respond({ day: })
      end

      def raise_breakdown(error)
        text = "TestTreaty, version 1: Checking the data raised #{error}"

        raise_with_status(Treaty::Exceptions::Execution, 500, text)
      end

      describe "in a response" do
        it "is a breakdown without a cause for an exception that has a status" do
          expect { respond_with(build_date("an exception that has a status")) }
            .to raise_breakdown("ActiveRecord::RecordNotFound (No calendar)").without_cause.raised_in(__FILE__)
        end

        it "is a breakdown without a cause for fail! of Servactory" do
          expect { respond_with(build_date("fail! of Servactory")) }
            .to raise_breakdown("ApplicationService::Exceptions::Failure (Calendar is closed)")
            .without_cause.raised_in(ApplicationService::Base.instance_method(:fail!).source_location.first)
        end

        it "is a breakdown with a cause for any other exception" do
          expect { respond_with(build_date("any other exception")) }
            .to raise_breakdown("RuntimeError (Calendar is closed)")
            .caused_by(RuntimeError, "Calendar is closed").raised_in(__FILE__)
        end

        { time: Time, datetime: DateTime }.each do |type, parent|
          it "is a breakdown for a #{type} too" do
            moment = Class.new(parent) { def iso8601 = raise("Calendar is closed") }.new(2025, 1, 15)
            contract = build_contract(response: proc { attribute(:starts_at, type, cast: :string) })

            expect { contract.respond({ starts_at: moment }) }
              .to raise_breakdown("RuntimeError (Calendar is closed)")
              .caused_by(RuntimeError, "Calendar is closed").raised_in(__FILE__)
          end
        end

        it "is a breakdown without a cause that names the whole chain if only the cause has a status" do
          day = build_date do
            raise ActiveRecord::RecordNotFound, "No calendar"
          rescue ActiveRecord::RecordNotFound
            raise "Calendar is closed"
          end

          expect { respond_with(day) }.to raise_breakdown(
            "RuntimeError (Calendar is closed) <- ActiveRecord::RecordNotFound (No calendar)"
          ).without_cause.raised_in(__FILE__)
        end
      end

      {
        "`computed:`" => lambda do |day|
          proc { date :day, computed: -> { day }, cast: { to: :string, message: "Wrong day" } }
        end,
        "`transform:` after `computed:`" => lambda do |day|
          proc { date :day, computed: -> { Date.current }, transform: ->(**) { day }, cast: :string }
        end,
        "a block of `default:`" => lambda do |day|
          proc { object(:post, :optional, default: -> { { day: } }) { date :day, cast: :string } }
        end
      }.each do |source, request_with|
        describe "in a request, from #{source}" do
          define_method(:request_date) do |failure|
            build_contract(request: request_with.call(build_date(failure))).request({})
          end

          it "is a refusal with the status of the exception" do
            expect { request_date("an exception that has a status") }
              .to raise_with_status(Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found")
              .caused_by(ActiveRecord::RecordNotFound, "No calendar")
          end

          it "is a refusal with the text of fail!" do
            expect { request_date("fail! of Servactory") }
              .to raise_with_status(Treaty::Exceptions::Failure, 422, "Calendar is closed")
              .caused_by(ApplicationService::Exceptions::Failure, "Calendar is closed")
          end

          it "is a breakdown with a cause for any other exception" do
            expect { request_date("any other exception") }
              .to raise_breakdown("RuntimeError (Calendar is closed)")
              .caused_by(RuntimeError, "Calendar is closed").raised_in(__FILE__)
          end
        end
      end

      failures.each do |failure|
        it "rejects the request for #{failure} if `transform:` made the date of what the client sent" do
          day = build_date(failure)
          contract = build_contract(request: proc { string :day, transform: ->(**) { day }, cast: :string })

          expect { contract.request({ day: "today" }) }.to raise_with_status(
            Treaty::Exceptions::Validation, 422, "Cast failed for attribute 'day' from 'string' to 'string'"
          )
        end
      end
    end

    describe "if the application gives a status to what an unreadable value raises" do
      before do
        allow(ActionDispatch::ExceptionWrapper).to receive(:rescue_responses).and_return(
          ActionDispatch::ExceptionWrapper.rescue_responses.merge("ArgumentError" => 400, "Date::Error" => 400)
        )
      end

      it "rejects what the client sent with the text of the option" do
        contract = build_contract(request: proc { string :age, cast: { to: :integer, message: "Enter a number" } })

        expect { contract.request({ age: "ten" }) }
          .to raise_with_status(Treaty::Exceptions::Validation, 422, "Enter a number")
          .caused_by(ArgumentError, 'invalid value for Integer(): "ten"')
      end

      [
        ["ten", :integer, 'ArgumentError (invalid value for Integer(): "ten")'],
        ["2025-02-30", :date, "Date::Error (invalid date)"],
        [["ten"], :integer, "ArgumentError (Cannot convert 'Array' to integer)"],
        [Date.new(2025, 1, 15), :boolean, "ArgumentError (Cannot convert 'Date' to boolean)"]
      ].each do |value, to, error|
        it "is a wrong value of `computed:` for #{value.inspect} to #{to}" do
          contract = build_contract(request: proc { string :age, computed: -> { value }, cast: to })

          expect { contract.request({}) }.to raise_with_status(
            Treaty::Exceptions::Execution,
            500,
            "TestTreaty, version 1: Option 'computed' returned a wrong value. " \
            "Cast failed for attribute 'age' from 'string' to '#{to}'. #{error}"
          ).without_cause
        end
      end

      it "is a wrong value of `computed:` with the text of `message:`" do
        contract = build_contract(
          request: proc { string :age, computed: -> { "ten" }, cast: { to: :integer, message: "Enter a number" } }
        )

        expect { contract.request({}) }.to raise_with_status(
          Treaty::Exceptions::Execution,
          500,
          "TestTreaty, version 1: Option 'computed' returned a wrong value. " \
          "Enter a number. ArgumentError (invalid value for Integer(): \"ten\")"
        ).without_cause
      end

      it "is a default that does not match its block" do
        contract = build_contract(
          request: proc { object(:post, :optional, default: -> { { age: "ten" } }) { string :age, cast: :integer } }
        )

        expect { contract.request({}) }.to raise_with_status(
          Treaty::Exceptions::Definition,
          500,
          "TestTreaty, version 1: Option 'default' does not match its block. " \
          "Cast failed for attribute 'post.age' from 'string' to 'integer'. " \
          "ArgumentError (invalid value for Integer(): \"ten\")"
        ).without_cause
      end

      it "is a wrong response" do
        contract = build_contract(response: proc { string :age, cast: :integer })

        expect { contract.respond({ age: "ten" }) }.to raise_with_status(
          Treaty::Exceptions::Execution,
          500,
          "TestTreaty, version 1, response: Cast failed for attribute 'age' from 'string' to 'integer'. " \
          "ArgumentError (invalid value for Integer(): \"ten\")"
        ).without_cause
      end
    end

    describe "with a message" do
      it_behaves_like "an option on every level", :string, { cast: { to: :integer, message: "Enter a number" } },
                      rejects: ["ten"], message: "Enter a number"

      it "gives the lambda the text of the cause" do
        contract = build_contract(
          request: proc { string :field, cast: { to: :date, message: ->(error:) { "Check the date. #{error}" } } }
        )

        expect { contract.request({ field: "monday" }) }.to raise_with_status(
          Treaty::Exceptions::Validation, 422, "Check the date. Cannot convert 'monday' to date"
        )
      end

      ["2025-01-15 10:30:00 +3", "2025-01-15 10:30:00 + 0300", "2025-01-15 10:30:00 UTC+0300"].each do |sent|
        it "gives the lambda a text about the whole string, not only about the offset of #{sent.inspect}" do
          contract = build_contract(request: proc { string :field, cast: { to: :time, message: ->(error:) { error } } })

          expect { contract.request({ field: sent }) }
            .to raise_with_status(Treaty::Exceptions::Validation, 422, "Cannot convert '#{sent}' to time")
        end
      end
    end
  end
end
