# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Modifiers::ComputedModifier do
  subject(:modifier) do
    described_class.new(
      attribute_name: :test_attribute,
      attribute_path: "test_attribute",
      attribute_type: :string,
      option_schema:
    )
  end

  describe "#validate_schema!" do
    context "when computed is a lambda" do
      let(:option_schema) { { is: ->(**attributes) { attributes.dig(:user, :name) }, message: nil } }

      it "accepts it" do
        expect { modifier.validate_schema! }.not_to raise_error
      end
    end

    context "when computed is a Proc" do
      let(:option_schema) { { is: proc { |**attributes| attributes.dig(:user, :name) }, message: nil } }

      it "accepts it" do
        expect { modifier.validate_schema! }.not_to raise_error
      end
    end

    context "when computed is not a Proc" do
      let(:option_schema) { { is: "not a proc", message: nil } }

      it "raises Definition that names the class", :aggregate_failures do
        expect { modifier.validate_schema! }.to(
          raise_error(Treaty::Exceptions::Definition) do |exception|
            expect(exception.message).to eq(
              "Option 'computed' for attribute 'test_attribute' must be a Proc or Lambda. Got: String"
            )
          end
        )
      end
    end
  end

  describe "#transform_value" do
    context "when computing full name from parts" do
      let(:option_schema) do
        {
          is: ->(**attributes) { "#{attributes.dig(:user, :first_name)} #{attributes.dig(:user, :last_name)}" },
          message: nil
        }
      end

      it "computes value from context data" do
        context = { user: { first_name: "John", last_name: "Doe" } }
        result = modifier.transform_value(nil, build_scope(context))
        expect(result).to eq("John Doe")
      end

      it "ignores the passed value and always computes from context" do
        context = { user: { first_name: "Jane", last_name: "Smith" } }
        result = modifier.transform_value("ignored value", build_scope(context))
        expect(result).to eq("Jane Smith")
      end
    end

    context "when computing word count from content" do
      let(:option_schema) do
        {
          is: ->(**attributes) { attributes.dig(:post, :content).to_s.split.size },
          message: nil
        }
      end

      it "computes word count" do
        context = { post: { content: "Hello world this is a test" } }
        result = modifier.transform_value(nil, build_scope(context))
        expect(result).to eq(6)
      end

      it "returns what the lambda makes of nil" do
        context = { post: { content: nil } }
        result = modifier.transform_value(nil, build_scope(context))
        expect(result).to eq(0)
      end
    end

    context "when computing total from quantity and price" do
      let(:option_schema) do
        {
          is: ->(**attributes) { attributes.dig(:order, :quantity).to_i * attributes.dig(:order, :unit_price).to_i },
          message: nil
        }
      end

      it "computes total from multiplication" do
        context = { order: { quantity: 5, unit_price: 100 } }
        result = modifier.transform_value(nil, build_scope(context))
        expect(result).to eq(500)
      end
    end

    context "when lambda raises an error" do
      let(:option_schema) { { is: ->(**attributes) { attributes.fetch(:missing_key) }, message: nil } }

      it "raises Treaty::Exceptions::Execution and keeps the error as the cause", :aggregate_failures do
        expect { modifier.transform_value(nil, build_scope) }.to(
          raise_error(Treaty::Exceptions::Execution) do |exception|
            expect(exception.message).to be_message_with_place(
              "Computed failed for attribute 'test_attribute'. KeyError (key not found: :missing_key)", __FILE__
            )
            expect(exception.cause).to be_a(KeyError)
          end
        )
      end
    end

    context "when custom error message is provided" do
      let(:option_schema) do
        {
          is: ->(**) { raise StandardError, "Custom error" },
          message: "Custom computed error for test_attribute"
        }
      end

      it "uses the custom message" do
        expect { modifier.transform_value(nil, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation, "Custom computed error for test_attribute")
        )
      end
    end

    context "when custom error message is a lambda" do
      let(:option_schema) do
        {
          is: ->(**) { raise StandardError, "original error" },
          message: ->(attribute:, error:) { "Computation failed for #{attribute}: #{error}" }
        }
      end

      it "evaluates the custom message lambda" do
        expect { modifier.transform_value(nil, build_scope) }.to(
          raise_error(
            Treaty::Exceptions::Validation,
            "Computation failed for test_attribute: original error"
          )
        )
      end
    end

    context "when accessing deeply nested data" do
      let(:option_schema) do
        {
          is: ->(**attributes) { attributes.dig(:order, :customer, :address, :city) },
          message: nil
        }
      end

      it "accesses deeply nested values" do
        context = { order: { customer: { address: { city: "New York" } } } }
        result = modifier.transform_value(nil, build_scope(context))
        expect(result).to eq("New York")
      end

      it "returns nil for missing nested paths" do
        context = { order: {} }
        result = modifier.transform_value(nil, build_scope(context))
        expect(result).to be_nil
      end
    end

    context "when accessing array data" do
      let(:option_schema) do
        {
          is: ->(**attributes) { attributes.dig(:post, :tags)&.join(", ") || "" },
          message: nil
        }
      end

      it "passes an array to the lambda" do
        context = { post: { tags: %w[ruby rails api] } }
        result = modifier.transform_value(nil, build_scope(context))
        expect(result).to eq("ruby, rails, api")
      end
    end

    context "when value is already present" do
      let(:option_schema) do
        {
          is: ->(**attributes) { "computed: #{attributes.dig(:data, :value)}" },
          message: nil
        }
      end

      it "always computes, ignoring existing value" do
        context = { data: { value: "from_context" } }
        result = modifier.transform_value("existing_value", build_scope(context))
        expect(result).to eq("computed: from_context")
      end
    end

    context "with an empty context" do
      let(:option_schema) do
        {
          is: ->(**attributes) { attributes.dig(:user, :name) || "default" },
          message: nil
        }
      end

      it "calls the lambda with nothing" do
        result = modifier.transform_value(nil, build_scope)
        expect(result).to eq("default")
      end
    end
  end

  describe "in a contract" do
    it_behaves_like "an option on every level", :string,
                    { computed: ->(**attributes) { attributes.to_s.include?("Hello") ? "greeting" : "other" } },
                    passes: { "Hello" => "greeting", "Bye" => "other" }
  end

  it "sees the whole array in every element" do
    contract = build_contract(
      request: proc do
        array :items do
          integer :price
          integer :total, computed: ->(items:) { items.sum { |item| item[:price] } }
        end
      end
    )

    expect(contract.request({ items: [{ price: 2 }, { price: 3 }] }))
      .to eq(items: [{ price: 2, total: 5 }, { price: 3, total: 5 }])
  end

  it "sees an undeclared field, a value sent for it and one whose condition is not met", :aggregate_failures do
    seen = nil
    contract = build_contract(
      request: proc do
        string :title
        string :draft, if: ->(**) { false }
        string :summary, computed: ->(**attributes) { (seen = attributes) && "computed" }
      end
    )
    sent = { title: "Hello", draft: "Text", summary: 1, admin: true }

    expect(contract.request(sent)).to eq(title: "Hello", summary: "computed")
    expect(seen).to eq(sent)
  end

  describe "of a required attribute that was not sent" do
    it "gives its value" do
      contract = build_contract(request: proc { string :title, :required, computed: ->(**) { "computed" } })

      expect(contract.request({})).to eq(title: "computed")
    end

    it "gives nil if the lambda returns nil, also next to a default that is nil" do
      contract = build_contract(request: proc { string :title, :required, computed: ->(**) {}, default: nil })

      expect(contract.request({})).to eq(title: nil)
    end

    it "gives a value that transform and cast then process" do
      contract = build_contract(
        request: proc do
          string :price, :required,
                 computed: ->(**) { "$42" }, transform: ->(value:) { value.delete("$") }, cast: :integer
        end
      )

      expect(contract.request({})).to eq(price: 42)
    end
  end

  it "rejects the request with its message even if the exception has a status in Rails" do
    failed = ->(**) { raise ActiveRecord::RecordNotFound, "Couldn't find Rate" }
    contract = build_contract(
      request: proc { string :currency, computed: { is: failed, message: "Try another currency" } }
    )

    expect { contract.request({}) }
      .to raise_with_status(Treaty::Exceptions::Validation, 422, "Try another currency")
      .caused_by(ActiveRecord::RecordNotFound, "Couldn't find Rate")
  end

  describe "of an attribute with a block" do
    it "goes through the block" do
      contract = build_contract(
        request: proc do
          object :meta, computed: ->(**) { { kind: "note", admin: true } } do
            string :kind
            string :status, default: "draft"
          end
        end
      )

      expect(contract.request({})).to eq(meta: { kind: "note", status: "draft" })
    end

    it "is an error of the application if the result does not suit the block" do
      contract = build_contract(
        request: proc do
          object :meta, computed: ->(**) { { kind: "coded" } } do
            string :kind
            string :code, :required, if: ->(meta:) { meta[:kind] == "coded" }
          end
        end
      )

      expect { contract.request({}) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        "TestTreaty, version 1: Option 'computed' returned a wrong value. " \
        "Attribute 'meta.code' is required but was not provided or is empty"
      )
    end
  end
end
