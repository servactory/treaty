# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Conditionals::Base do
  subject(:conditional) do
    described_class.new(
      attribute_name: :test_attribute,
      attribute_path: "test_attribute",
      attribute_type: :string,
      option_schema:
    )
  end

  let(:option_schema) { ->(post:) { post[:published_at].present? } }

  describe "a condition of a subclass" do
    subject(:conditional) do
      Class.new(described_class) do
        def taken?(scope) = truthy?(scope, "treaty.attributes.conditionals.if.evaluation_error")
      end.new(
        attribute_name: :test_attribute,
        attribute_path: "test_attribute",
        attribute_type: :string,
        option_schema:
      )
    end

    context "when the lambda is written with a message" do
      let(:option_schema) { { is: ->(post:) { post[:published_at] }, message: nil } }

      it "is true or false, whatever the lambda returns", :aggregate_failures do
        expect(conditional.taken?(build_scope({ post: { published_at: Time.current } }))).to be(true)
        expect(conditional.taken?(build_scope({ post: { published_at: nil } }))).to be(false)
      end
    end

    context "when the lambda raises an error that has a status in Rails" do
      let(:option_schema) { ->(**) { raise ActiveRecord::RecordNotFound, "Couldn't find Post" } }

      it "raises a rejection with that status" do
        expect { conditional.taken?(build_scope) }.to raise_error(
          an_instance_of(Treaty::Exceptions::Rejection)
            .and(having_attributes(message: "Request rejected: Not Found", status: 404))
        )
      end
    end
  end

  describe "#validate_value!" do
    context "when called with any value" do
      it "does not raise error for nil" do
        expect { conditional.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "does not raise error for string" do
        expect { conditional.validate_value!("test", build_scope) }.not_to raise_error
      end

      it "does not raise error for integer" do
        expect { conditional.validate_value!(123, build_scope) }.not_to raise_error
      end

      it "does not raise error for hash" do
        expect { conditional.validate_value!({ key: "value" }, build_scope) }.not_to raise_error
      end

      it "does not raise error for array" do
        expect { conditional.validate_value!([1, 2, 3], build_scope) }.not_to raise_error
      end

      it "does not raise error for boolean" do
        expect { conditional.validate_value!(true, build_scope) }.not_to raise_error
      end
    end
  end

  describe "#transform_value" do
    context "when called with any value" do
      it "returns nil unchanged" do
        result = conditional.transform_value(nil, build_scope)
        expect(result).to be_nil
      end

      it "returns string unchanged" do
        result = conditional.transform_value("test", build_scope)
        expect(result).to eq("test")
      end

      it "returns integer unchanged" do
        result = conditional.transform_value(123, build_scope)
        expect(result).to eq(123)
      end

      it "returns hash unchanged" do
        hash = { key: "value" }
        result = conditional.transform_value(hash, build_scope)
        expect(result).to eq(hash)
      end

      it "returns array unchanged" do
        array = [1, 2, 3]
        result = conditional.transform_value(array, build_scope)
        expect(result).to eq(array)
      end

      it "returns boolean unchanged" do
        result = conditional.transform_value(true, build_scope)
        expect(result).to be(true)
      end

      it "returns same object reference" do
        object = { complex: { nested: "data" } }
        result = conditional.transform_value(object, build_scope)
        expect(result).to be(object)
      end
    end
  end
end
