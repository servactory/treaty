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

    context "when lambda raises an error that has a status in Rails" do
      let(:option_schema) { { is: ->(**) { raise ActiveRecord::RecordNotFound, "Couldn't find Rate" }, message: nil } }

      it "raises a rejection with that status" do
        expect { modifier.transform_value(nil, build_scope) }.to raise_error(
          an_instance_of(Treaty::Exceptions::Rejection)
            .and(having_attributes(message: "Request rejected: Not Found", status: 404))
        )
      end
    end

    context "when lambda raises an error and the message lambda returns nil" do
      let(:option_schema) { { is: ->(**) { raise "No rate" }, message: ->(**) {} } }

      it "raises a validation error with the usual message" do
        expect { modifier.transform_value(nil, build_scope) }.to raise_error(
          Treaty::Exceptions::Validation,
          "Computed failed for attribute 'test_attribute'"
        )
      end
    end

    context "when lambda names one field and params of a controller have string keys" do
      let(:option_schema) { { is: ->(user:) { user }, message: nil } }

      it "passes the field as it came" do
        user = { name: "Ann" }.with_indifferent_access

        expect(modifier.transform_value(nil, build_scope({ user:, page: 1 }.with_indifferent_access)))
          .to be_a(ActiveSupport::HashWithIndifferentAccess).and(eq(user))
      end
    end

    context "when a name is there as a symbol and as a string" do
      let(:option_schema) { { is: ->(id:) { id }, message: nil } }

      it "passes the value of the symbol whichever comes first", :aggregate_failures do
        expect(modifier.transform_value(nil, build_scope({ :id => "symbol", "id" => "string" }))).to eq("symbol")
        expect(modifier.transform_value(nil, build_scope({ "id" => "string", :id => "symbol" }))).to eq("symbol")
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

  detect = ->(**attributes) { attributes.to_s.include?("Hello") ? "greeting" : "other" }

  { "computed: lambda" => detect, "computed: { is: lambda }" => { is: detect } }.each do |form, computed|
    describe form do
      it_behaves_like "an option on every level", :string, { computed:, required: false },
                      passes: { "Hello" => "greeting", "Bye" => "other", nil => "other" }
      it_behaves_like "an option on every level", :string, { computed:, required: false },
                      passes: { "Hello" => "greeting", "Bye" => "other", nil => "other" }, entity: true
      it_behaves_like "an option on every level", :string, { computed:, required: false },
                      passes: { LevelCatalog::ABSENT => "other" }, levels: LevelCatalog.names - [:self]
    end
  end

  describe "with a lambda that returns another type" do
    it_behaves_like "an option on every level", :string, { computed: ->(**) { [1, 2] }, required: false },
                    passes: { "Hello" => [1, 2] }
  end

  describe "with a lambda that returns nil" do
    it_behaves_like "an option on every level", :string, { computed: ->(**) {}, required: false },
                    passes: { "Hello" => nil }
  end

  describe "in an array" do
    let(:sent) { { items: [{ price: 2 }, { price: 3 }] } }
    let(:declaration) do
      proc do
        array :items do
          integer :price
          integer :total, :optional, computed: ->(**attributes) { attributes[:items].sum { |item| item[:price] } }
        end
      end
    end

    it "sees the whole array in a request" do
      expect(build_contract(request: declaration).request(sent))
        .to eq(items: [{ price: 2, total: 5 }, { price: 3, total: 5 }])
    end

    it "sees the whole array in a response" do
      expect(build_contract(response: declaration).respond(sent))
        .to eq(items: [{ price: 2, total: 5 }, { price: 3, total: 5 }])
    end
  end

  describe "with an undeclared field and a value for the computed attribute" do
    let(:author) do
      stub_const("User", Class.new do
        include ActiveModel::Model

        attr_accessor :name
      end).new(name: "Ann")
    end
    let(:seen) { [] }
    let(:fields) do
      calls = seen
      proc do
        string :title
        string :summary, :optional, computed: ->(**attributes) { "computed #{calls.push(attributes).size}" }
      end
    end

    describe "in the root" do
      let(:sent) { { title: "Hello", summary: "sent", author: } }

      it "sees both in a request, and neither reaches the service", :aggregate_failures do
        expect(build_contract(request: fields).request(sent)).to eq(title: "Hello", summary: "computed 1")
        expect(seen).to eq([sent])
      end

      it "sees both in a response, and neither reaches the client", :aggregate_failures do
        expect(build_contract(response: fields).respond(sent)).to eq(title: "Hello", summary: "computed 1")
        expect(seen).to eq([sent])
      end
    end

    describe "in an object" do
      let(:sent) { { post: { title: "Hello", summary: "sent", author: } } }
      let(:declaration) do
        attributes = fields
        proc { object(:post, &attributes) }
      end

      it "sees both in a request, and neither reaches the service", :aggregate_failures do
        expect(build_contract(request: declaration).request(sent))
          .to eq(post: { title: "Hello", summary: "computed 1" })
        expect(seen).to eq([sent])
      end

      it "sees both in a response, and neither reaches the client", :aggregate_failures do
        expect(build_contract(response: declaration).respond(sent))
          .to eq(post: { title: "Hello", summary: "computed 1" })
        expect(seen).to eq([sent])
      end
    end
  end

  describe "with an attribute whose condition is false" do
    let(:sent) { { post: { title: "Hello", draft: "Text" } } }
    let(:declaration) do
      proc do
        object :post do
          string :title
          string :draft, if: ->(**) { false }
          string :summary, :optional, computed: ->(**attributes) { attributes[:post][:draft] }
        end
      end
    end

    it "sees its value in a request, and the attribute does not reach the service" do
      expect(build_contract(request: declaration).request(sent)).to eq(post: { title: "Hello", summary: "Text" })
    end

    it "sees its value in a response, and the attribute does not reach the client" do
      expect(build_contract(response: declaration).respond(sent)).to eq(post: { title: "Hello", summary: "Text" })
    end
  end

  describe "with an attribute whose condition is true" do
    let(:sent) { { post: { title: "Hello", draft: "Text" } } }
    let(:declaration) do
      proc do
        object :post do
          string :title
          string :draft, if: ->(**) { true }
          string :summary, :optional, computed: ->(post:) { post[:draft] }
        end
      end
    end

    it "sees its value in a request, and the attribute reaches the service" do
      expect(build_contract(request: declaration).request(sent))
        .to eq(post: { title: "Hello", draft: "Text", summary: "Text" })
    end

    it "sees its value in a response, and the attribute reaches the client" do
      expect(build_contract(response: declaration).respond(sent))
        .to eq(post: { title: "Hello", draft: "Text", summary: "Text" })
    end
  end

  describe "with a lambda that raises and a message" do
    it_behaves_like "an option on every level", :string,
                    { computed: { is: ->(**) { raise "No rate" }, message: "Try another currency" }, required: false },
                    rejects: ["Hello"], message: "Try another currency", sides: %i[request]

    {
      "an error" => RuntimeError.new("No rate"),
      "an error that has a status in Rails" => ActiveRecord::RecordNotFound.new("Couldn't find Rate")
    }.each do |title, error|
      {
        "a text" => "Try another currency",
        "a lambda" => ->(attribute:, **) { "Try another #{attribute}" }
      }.each do |form, message|
        it "rejects the request with #{form} and keeps #{title} as the cause", :aggregate_failures do
          contract = build_contract(
            request: proc { string :currency, :optional, computed: { is: ->(**) { raise error }, message: } }
          )

          expect { contract.request({ currency: "EUR" }) }.to raise_error(
            an_instance_of(Treaty::Exceptions::Validation)
              .and(having_attributes(message: "Try another currency", cause: equal(error)))
          )
          expect(contract).not_to be_called
        end
      end
    end
  end

  describe "of a required attribute" do
    it_behaves_like "an option on every level", :string, { computed: ->(**) { "computed" }, required: true },
                    passes: { LevelCatalog::ABSENT => "computed", nil => "computed", 1 => "computed" },
                    levels: LevelCatalog.names - [:self]

    it "shows the lambda a sent value of a wrong type" do
      contract = build_contract(request: proc { string :title, computed: ->(title:) { title.class.name } })

      expect(contract.request({ title: 1 })).to eq(title: "Integer")
    end
  end

  describe "of a required attribute with a lambda and a default that give nil" do
    it_behaves_like "an option on every level", :string, { computed: ->(**) {}, default: nil, required: true },
                    passes: { LevelCatalog::ABSENT => nil }, levels: LevelCatalog.names - [:self]
  end

  describe "with transform and cast" do
    it_behaves_like "an option on every level", :string,
                    { computed: ->(**) { "$42" }, transform: ->(value:) { value.delete("$") }, cast: :integer },
                    passes: { LevelCatalog::ABSENT => 42 }, levels: LevelCatalog.names - [:self]
  end

  describe "of an attribute with a block" do
    it "goes through the block" do
      contract = build_contract(
        request: proc do
          object(:meta, :optional, computed: ->(**) { { kind: "note", admin: true } }) do
            string :kind
            string :status, default: "draft"
          end
        end
      )

      expect(contract.request({})).to eq(meta: { kind: "note", status: "draft" })
    end

    it "goes through the block of an array" do
      declaration = proc do
        array(:rows, :optional, computed: ->(**) { [{ title: " Hello ", admin: true }] }) do
          string :title, transform: ->(value:) { value.strip }
        end
      end
      contract = build_contract(request: declaration, response: declaration)

      expect([contract.request({}), contract.respond({})]).to eq([{ rows: [{ title: "Hello" }] }] * 2)
    end
  end

  describe "with a result that does not suit the attribute" do
    {
      "its block" => [
        proc { object(:meta, :optional, computed: ->(**) { { kind: 5 } }) { string :kind } },
        "Attribute 'meta.kind' must be a String, got Integer"
      ],
      "a condition in its block" => [
        proc do
          object :meta, :optional, computed: ->(**) { { kind: "coded" } } do
            string :kind
            string :code, :required, if: ->(meta:) { meta[:kind] == "coded" }
          end
        end,
        "Attribute 'meta.code' is required but was not provided or is empty"
      ],
      "cast" => [
        proc { string :number, :optional, computed: ->(**) { "abc" }, cast: :integer },
        "Cast failed for attribute 'number' from 'string' to 'integer'. " \
        'ArgumentError (invalid value for Integer(): "abc")'
      ]
    }.each do |title, (declaration, text)|
      it "raises Execution in a request, because the client did not send it: #{title}" do
        contract = build_contract(request: declaration)

        expect { contract.request({}) }.to raise_error(
          Treaty::Exceptions::Execution,
          "TestTreaty, version 1: Option 'computed' returned a wrong value. #{text}"
        )
      end

      it "raises Execution in a response: #{title}" do
        expect(build_contract(response: declaration)).to reject_response({})
          .with_message("TestTreaty, version 1, response: #{text}")
      end
    end
  end
end
