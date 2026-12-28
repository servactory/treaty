# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Modifiers::TransformModifier do
  subject(:modifier) do
    described_class.new(
      attribute_name: :test_attribute,
      attribute_path: "test_attribute",
      attribute_type: :string,
      option_schema:
    )
  end

  describe "#validate_schema!" do
    context "when transform is a lambda" do
      let(:option_schema) { { is: ->(value:) { value.upcase }, message: nil } }

      it "accepts it" do
        expect { modifier.validate_schema! }.not_to raise_error
      end
    end

    context "when transform is a Proc" do
      let(:option_schema) { { is: proc { |value:| value.upcase }, message: nil } }

      it "accepts it" do
        expect { modifier.validate_schema! }.not_to raise_error
      end
    end

    context "when transform is not a Proc" do
      let(:option_schema) { { is: "not a proc", message: nil } }

      it "raises Definition that names the class", :aggregate_failures do
        expect { modifier.validate_schema! }.to(
          raise_error(Treaty::Exceptions::Definition) do |exception|
            expect(exception.message).to eq(
              "Option 'transform' for attribute 'test_attribute' must be a Proc or Lambda. Got: String"
            )
          end
        )
      end
    end
  end

  describe "#transform_value" do
    context "when value is nil" do
      let(:option_schema) { { is: ->(value:) { value.strip.upcase }, message: nil } }

      it "returns nil without calling lambda" do
        result = modifier.transform_value(nil, build_scope)
        expect(result).to be_nil
      end
    end

    context "when lambda returns a value" do
      let(:option_schema) { { is: ->(value:) { value.strip.upcase }, message: nil } }

      it "transforms the value" do
        result = modifier.transform_value("  hello world  ", build_scope)
        expect(result).to eq("HELLO WORLD")
      end
    end

    context "when lambda raises an error" do
      let(:option_schema) { { is: ->(value:) { value.some_undefined_method }, message: nil } }

      it "catches the error and raises Treaty::Exceptions::Validation", :aggregate_failures do
        expect { modifier.transform_value("test", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to eq("Transform failed for attribute 'test_attribute'")
            expect(exception.cause).to be_a(NoMethodError)
          end
        )
      end
    end

    context "when custom error message is provided" do
      let(:option_schema) do
        {
          is: ->(**) { raise StandardError, "Custom error" },
          message: "Custom transform error for test_attribute"
        }
      end

      it "uses the custom message" do
        expect { modifier.transform_value("test", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation, "Custom transform error for test_attribute")
        )
      end
    end

    context "with advanced transformations" do
      let(:option_schema) { { is: ->(value:) { value * 100 }, message: nil } }

      it "applies numeric transformations" do
        result = modifier.transform_value(10, build_scope)
        expect(result).to eq(1000)
      end
    end

    context "with chained string operations" do
      let(:option_schema) { { is: ->(value:) { value.strip.downcase.gsub(/\s+/, "_") }, message: nil } }

      it "applies multiple transformations" do
        result = modifier.transform_value("  Hello   World  ", build_scope)
        expect(result).to eq("hello_world")
      end
    end
  end

  describe "in a contract" do
    it_behaves_like "an option on every level", :string, { transform: ->(value:) { value.strip }, required: false },
                    passes: { " Hello " => "Hello", nil => nil }

    it "rejects the request with its message even if the exception has a status in Rails" do
      failed = ->(**) { raise ActiveRecord::RecordNotFound, "Couldn't find Product" }
      contract = build_contract(
        request: proc { string :product, transform: { is: failed, message: "Choose another product" } }
      )

      expect { contract.request({ product: "1" }) }
        .to raise_with_status(Treaty::Exceptions::Validation, 422, "Choose another product")
        .caused_by(ActiveRecord::RecordNotFound, "Couldn't find Product")
    end

    it "rejects the request with a text of its own if the lambda calls a contract that rejects the value" do
      nested = build_contract(request: proc { integer :id }, name: "NestedTreaty")
      contract = build_contract(
        request: proc { string :title, transform: ->(value:) { nested.request({ id: value }) } }
      )

      expect { contract.request({ title: "Hello" }) }
        .to raise_with_status(Treaty::Exceptions::Validation, 422, "Transform failed for attribute 'title'")
    end
  end

  describe "of an attribute with a block" do
    it "gets the value after its attributes have been processed" do
      contract = build_contract(
        request: proc do
          object(:range, transform: ->(value:) { value.values }) { string :from, cast: :integer, as: :start }
          array(:ids, transform: ->(value:) { value.sum }) { string :_self, cast: :integer }
        end
      )

      expect(contract.request({ range: { from: "1", to: "2" }, ids: %w[1 2] })).to eq(range: [1], ids: 3)
    end
  end
end
