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

    it_behaves_like "an option on every level", :string, { cast: :integer }, passes: { "42" => 42 }, rejects: ["ten"]

    time = Time.new(2025, 1, 15, 1, 30, 0, "+09:00")
    datetime = DateTime.new(2025, 1, 15, 1, 30, 0, "+09:00")
    time_with_zone = Time.utc(2025, 1, 15, 16, 30).in_time_zone("Asia/Tokyo")

    {
      %i[string integer] => { " 42 " => 42, "010" => 10 },
      %i[string boolean] => { " Yes " => true },
      %i[string date] => { "2025-01-15" => Date.new(2025, 1, 15) },
      %i[integer date] => { 1_736_881_200 => Date.new(2025, 1, 15) },
      %i[date string] => { Date.new(2025, 1, 15) => "2025-01-15" },
      %i[date integer] => { Date.new(2025, 1, 15) => 1_736_879_400 },
      %i[date date] => { Date.new(2025, 1, 15) => Date.new(2025, 1, 15) },
      %i[time string] => { time_with_zone => "2025-01-16T01:30:00+09:00" },
      %i[time integer] => { time => 1_736_872_200 },
      %i[time date] => { time_with_zone => Date.new(2025, 1, 16) },
      %i[datetime integer] => { datetime => 1_736_872_200 },
      %i[datetime date] => { datetime => Date.new(2025, 1, 15) }
    }.each do |(from, to), values|
      values.each do |sent, received|
        it "turns #{sent.inspect} into #{received.inspect} from #{from} to #{to}" do
          contract = build_contract(request: proc { attribute(:field, from, cast: to) })

          expect(contract.request({ field: sent })).to eql(field: received)
        end
      end
    end

    {
      %i[string time] => { "2025-01-15T01:30:00+09:00" => "2025-01-15T01:30:00+09:00" },
      %i[string datetime] => { "2025-01-15T01:30:00+09:00" => "2025-01-15T01:30:00+09:00" },
      %i[integer time] => { 1_736_937_000 => "2025-01-15T16:00:00+05:30" },
      %i[integer datetime] => { 1_736_937_000 => "2025-01-15T16:00:00+05:30" },
      %i[date time] => { Date.new(2025, 1, 15) => "2025-01-15T00:00:00+05:30" },
      %i[date datetime] => { Date.new(1500, 1, 15) => "1500-01-15T00:00:00+05:53" },
      %i[time time] => { time => "2025-01-15T01:30:00+09:00", time_with_zone => "2025-01-16T01:30:00+09:00" },
      %i[time datetime] => { time => "2025-01-15T01:30:00+09:00" },
      %i[datetime time] => { datetime => "2025-01-15T01:30:00+09:00" },
      %i[datetime datetime] => { time_with_zone => "2025-01-16T01:30:00+09:00" }
    }.each do |(from, to), values|
      values.each do |sent, received|
        it "turns #{sent.inspect} into #{received} from #{from} to #{to}" do
          contract = build_contract(request: proc { attribute(:field, from, cast: to) })

          expect(contract.request({ field: sent })).to match(
            field: an_instance_of(to == :time ? Time : DateTime).and(have_attributes(iso8601: received))
          )
        end
      end
    end

    describe "from a string that is not a decimal integer" do
      it_behaves_like "an option", :string, { cast: :integer }, rejects: %w[1_000 0d10 0x1F 1.5]
    end

    it "turns an empty string into nil, but leaves it as it is if the target is a string too" do
      contract = build_contract(
        request: proc do
          string :day, :optional, cast: :date
          string :note, :optional, cast: :string
        end
      )

      expect(contract.request({ day: "", note: "" })).to eq(day: nil, note: "")
    end

    it "does not accept an empty string in place of an integer" do
      contract = build_contract(request: proc { integer :active, :optional, cast: :boolean })

      expect(contract).to reject_request({ active: "" })
        .with_message("Attribute 'active' must be an Integer, got String")
    end

    it "hides the value and the cause from the client" do
      contract = build_contract(request: proc { string :field, cast: :integer })

      expect { contract.request({ field: "1_000" }) }
        .to raise_with_status(
          Treaty::Exceptions::Validation, 422, "Cast failed for attribute 'field' from 'string' to 'integer'"
        ).caused_by(ArgumentError, "Cannot convert '1_000' to integer")
    end

    it "gives the lambda of the message the text of the cause" do
      contract = build_contract(
        request: proc { string :field, cast: { to: :date, message: ->(error:) { "Check the date. #{error}" } } }
      )

      expect { contract.request({ field: "monday" }) }.to raise_with_status(
        Treaty::Exceptions::Validation, 422, "Check the date. Cannot convert 'monday' to date"
      )
    end

    it "is a breakdown if a method of an object from a service fails" do
      age = Class.new { def ==(_other) = raise("No age") }.new
      contract = build_contract(response: proc { string :age, cast: :integer })

      expect { contract.respond({ age: }) }
        .to raise_breakdown("RuntimeError (No age)").caused_by(RuntimeError, "No age").raised_in(__FILE__)
    end

    it "is a breakdown if transform returned an object whose `is_a?` fails" do
      value = Class.new { def is_a?(_class) = raise("No class") }.new
      contract = build_contract(response: proc { string :age, transform: ->(**) { value }, cast: :integer })

      expect { contract.respond({ age: "7" }) }
        .to raise_breakdown("RuntimeError (No class)").caused_by(RuntimeError, "No class").raised_in(__FILE__)
    end

    it "is a breakdown if a method of a date from a service fails" do
      day = Class.new(Date) { def iso8601 = raise("Calendar is closed") }.new(2025, 1, 15)
      contract = build_contract(response: proc { date :day, cast: { to: :string, message: "Wrong day" } })

      expect { contract.respond({ day: }) }
        .to raise_breakdown("RuntimeError (Calendar is closed)")
        .caused_by(RuntimeError, "Calendar is closed").raised_in(__FILE__)
    end

    describe "if the application gives a status to what an unreadable value raises" do
      before do
        allow(ActionDispatch::ExceptionWrapper).to receive(:rescue_responses).and_return(
          ActionDispatch::ExceptionWrapper.rescue_responses.merge("ArgumentError" => 400)
        )
      end

      [
        ["ten", :integer, 'ArgumentError (invalid value for Integer(): "ten")'],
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
    end
  end
end
