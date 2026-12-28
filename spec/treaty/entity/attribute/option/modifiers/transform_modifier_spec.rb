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

    context "when lambda raises an error that has a status in Rails" do
      let(:option_schema) { { is: ->(**) { raise ActiveRecord::RecordNotFound, "Couldn't find Post" }, message: nil } }

      it "raises a rejection with that status" do
        expect { modifier.transform_value("1", build_scope) }.to raise_error(
          an_instance_of(Treaty::Exceptions::Rejection)
            .and(having_attributes(message: "Request rejected: Not Found", status: 404))
        )
      end
    end

    context "when lambda calls a contract that rejects the value" do
      let(:option_schema) do
        contract = build_contract(request: proc { string :title, :required })

        { is: ->(value:) { contract.request({ title: value }) }, message: nil }
      end

      it "raises a validation error with a text of its own" do
        expect { modifier.transform_value("", build_scope) }.to raise_error(
          Treaty::Exceptions::Validation,
          "Transform failed for attribute 'test_attribute'"
        )
      end
    end

    context "when lambda raises an error and the message lambda returns nil" do
      let(:option_schema) { { is: ->(**) { raise "Out of stock" }, message: ->(**) {} } }

      it "uses the usual message" do
        expect { modifier.transform_value("test", build_scope) }.to raise_error(
          Treaty::Exceptions::Validation,
          "Transform failed for attribute 'test_attribute'"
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

  strip = ->(value:) { value.strip }

  { "transform: lambda" => strip, "transform: { is: lambda }" => { is: strip } }.each do |form, transform|
    describe form do
      it_behaves_like "an option on every level", :string, { transform: },
                      passes: { " Hello " => "Hello" }
      it_behaves_like "an option on every level", :string, { transform: },
                      passes: { " Hello " => "Hello" }, entity: true
    end
  end

  describe "with null" do
    it_behaves_like "an option on every level", :string, { transform: ->(**) { "called" }, required: false },
                    passes: { nil => nil }
  end

  describe "with a lambda that returns another type" do
    it_behaves_like "an option on every level", :string, { transform: ->(value:) { value.split(",") } },
                    passes: { "ruby,rails" => %w[ruby rails] }
  end

  describe "with a lambda that returns nil" do
    it_behaves_like "an option on every level", :string, { transform: ->(**) {}, required: false },
                    passes: { "Hello" => nil }
  end

  describe "with a lambda that returns a model in a response" do
    let(:user) do
      stub_const("User", Class.new do
        include ActiveModel::Model
        include ActiveModel::Attributes
        include ActiveModel::Serializers::JSON

        attribute :name, :string
        attribute :password, :string

        def serializable_hash(_options = nil)
          { "name" => name }
        end
      end).new(name: "Ann", password: "secret")
    end

    it "gives the client the JSON of the model" do
      users = { "1" => user }
      contract = build_contract(response: proc { string :author, transform: ->(value:) { users.fetch(value) } })

      expect(JSON.parse(contract.respond({ author: "1" }).to_json)).to eq("author" => { "name" => "Ann" })
    end
  end

  describe "with a lambda that raises and a message" do
    it_behaves_like "an option on every level", :string,
                    { transform: { is: ->(**) { raise "Out of stock" }, message: "Choose another product" } },
                    rejects: ["Hello"], message: "Choose another product", sides: %i[request]

    {
      "an error" => RuntimeError.new("Out of stock"),
      "an error that has a status in Rails" => ActiveRecord::RecordNotFound.new("Couldn't find Product")
    }.each do |title, error|
      {
        "a text" => "Choose another product",
        "a lambda" => ->(attribute:, **) { "Choose another #{attribute}" }
      }.each do |form, message|
        it "rejects the request with #{form} and keeps #{title} as the cause", :aggregate_failures do
          contract = build_contract(
            request: proc { string :product, transform: { is: ->(**) { raise error }, message: } }
          )

          expect { contract.request({ product: "1" }) }.to raise_error(
            an_instance_of(Treaty::Exceptions::Validation)
              .and(having_attributes(message: "Choose another product", cause: equal(error)))
          )
          expect(contract).not_to be_called
        end
      end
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
