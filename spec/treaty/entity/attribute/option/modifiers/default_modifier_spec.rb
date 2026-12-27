# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Modifiers::DefaultModifier do
  subject(:modifier) do
    described_class.new(
      attribute_name: :limit,
      attribute_path: "limit",
      attribute_type: :integer,
      option_schema:
    )
  end

  describe "#validate_schema!" do
    context "with static integer value" do
      let(:option_schema) { { is: 12, message: nil } }

      it "accepts it" do
        expect { modifier.validate_schema! }.not_to raise_error
      end
    end

    context "with static string value" do
      let(:option_schema) { { is: "pending", message: nil } }

      it "accepts it" do
        expect { modifier.validate_schema! }.not_to raise_error
      end
    end

    context "with Proc value" do
      let(:option_schema) { { is: -> { 42 }, message: nil } }

      it "accepts it" do
        expect { modifier.validate_schema! }.not_to raise_error
      end
    end

    context "with nil value" do
      let(:option_schema) { { is: nil, message: nil } }

      it "accepts it" do
        expect { modifier.validate_schema! }.not_to raise_error
      end
    end
  end

  describe "#transform_value" do
    context "when value is nil" do
      context "with static integer default" do
        let(:option_schema) { { is: 12, message: nil } }

        it "returns the default value" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to eq(12)
        end
      end

      context "with static string default" do
        let(:option_schema) { { is: "pending", message: nil } }

        it "returns the default value" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to eq("pending")
        end
      end

      context "with static boolean default (false)" do
        let(:option_schema) { { is: false, message: nil } }

        it "returns the default value" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to be false
        end
      end

      context "with static boolean default (true)" do
        let(:option_schema) { { is: true, message: nil } }

        it "returns the default value" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to be true
        end
      end

      context "with Proc default" do
        let(:option_schema) { { is: -> { 42 }, message: nil } }

        it "calls the Proc and returns its value" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to eq(42)
        end
      end

      context "with Proc that generates dynamic value" do
        let(:time) { Time.new(2025, 2, 21, 0, 0, 0) }
        let(:option_schema) { { is: -> { time }, message: nil } }

        it "calls the Proc and returns dynamic value" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to eq(time)
        end
      end
    end

    context "when Proc raises an error" do
      let(:option_schema) { { is: -> { raise "No settings" }, message: nil } }

      it "raises Treaty::Exceptions::Execution and keeps the error as the cause" do
        expect { modifier.transform_value(nil, build_scope) }.to raise_error(
          an_instance_of(Treaty::Exceptions::Execution).and(
            having_attributes(
              message: be_message_with_place(
                "Default failed for attribute 'limit'. RuntimeError (No settings)", __FILE__
              ),
              cause: having_attributes(message: "No settings")
            )
          )
        )
      end
    end

    context "when Proc raises an error that has a status in Rails" do
      let(:option_schema) { { is: -> { raise ActiveRecord::RecordNotFound, "Couldn't find Plan" }, message: nil } }

      it "raises a rejection with that status" do
        expect { modifier.transform_value(nil, build_scope) }.to raise_error(
          an_instance_of(Treaty::Exceptions::Rejection)
            .and(having_attributes(message: "Request rejected: Not Found", status: 404))
        )
      end
    end

    context "when value is not nil" do
      let(:option_schema) { { is: 12, message: nil } }

      context "with integer value" do
        it "returns the original value" do
          result = modifier.transform_value(5, build_scope)
          expect(result).to eq(5)
        end
      end

      context "with string value" do
        it "returns the original value" do
          result = modifier.transform_value("custom", build_scope)
          expect(result).to eq("custom")
        end
      end

      context "with empty string" do
        it "returns the empty string (not replaced)" do
          result = modifier.transform_value("", build_scope)
          expect(result).to eq("")
        end
      end

      context "with empty array" do
        it "returns the empty array (not replaced)" do
          result = modifier.transform_value([], build_scope)
          expect(result).to eq([])
        end
      end

      context "with empty hash" do
        it "returns the empty hash (not replaced)" do
          result = modifier.transform_value({}, build_scope)
          expect(result).to eq({})
        end
      end

      context "with false value" do
        it "returns false (not replaced)" do
          result = modifier.transform_value(false, build_scope)
          expect(result).to be false
        end
      end

      context "with zero value" do
        it "returns zero (not replaced)" do
          result = modifier.transform_value(0, build_scope)
          expect(result).to eq(0)
        end
      end
    end

    describe "nil as the default and repeated calls" do
      context "when default is nil and value is nil" do
        let(:option_schema) { { is: nil, message: nil } }

        it "returns nil" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to be_nil
        end
      end

      context "when Proc default returns nil" do
        let(:option_schema) { { is: -> {}, message: nil } }

        it "returns nil from Proc" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to be_nil
        end
      end

      context "when Proc default is called multiple times" do
        let(:counter) { [0] }
        let(:option_schema) { { is: -> { counter[0] += 1 }, message: nil } }

        it "executes the Proc each time", :aggregate_failures do
          expect(modifier.transform_value(nil, build_scope)).to eq(1)
          expect(modifier.transform_value(nil, build_scope)).to eq(2)
          expect(modifier.transform_value(nil, build_scope)).to eq(3)
        end
      end
    end
  end
end
