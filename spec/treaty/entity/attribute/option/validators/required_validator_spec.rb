# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Validators::RequiredValidator do
  subject(:validator) do
    described_class.new(
      attribute_name: :title,
      attribute_path: "title",
      attribute_type: :string,
      option_schema:
    )
  end

  describe "#validate_schema!" do
    context "when required is true" do
      let(:option_schema) { { is: true, message: nil } }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end

    context "when required is false" do
      let(:option_schema) { { is: false, message: nil } }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end
  end

  describe "#validate_value!" do
    context "when required: true" do
      let(:option_schema) { { is: true, message: nil } }

      context "with present value" do
        it "accepts a string" do
          expect { validator.validate_value!("hello", build_scope) }.not_to raise_error
        end

        it "accepts an array" do
          expect { validator.validate_value!([1, 2, 3], build_scope) }.not_to raise_error
        end

        it "accepts a hash" do
          expect { validator.validate_value!({ key: "value" }, build_scope) }.not_to raise_error
        end

        it "accepts an integer" do
          expect { validator.validate_value!(123, build_scope) }.not_to raise_error
        end

        it "accepts false" do
          expect { validator.validate_value!(false, build_scope) }.not_to raise_error
        end

        it "accepts zero" do
          expect { validator.validate_value!(0, build_scope) }.not_to raise_error
        end
      end

      context "with nil value" do
        it "raises validation error", :aggregate_failures do
          expect { validator.validate_value!(nil, build_scope) }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to eq(
                "Attribute 'title' is required but was not provided or is empty"
              )
            end
          )
        end
      end

      context "with empty string" do
        it "raises validation error", :aggregate_failures do
          expect { validator.validate_value!("", build_scope) }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to eq(
                "Attribute 'title' is required but was not provided or is empty"
              )
            end
          )
        end
      end

      context "with empty array" do
        it "raises validation error", :aggregate_failures do
          expect { validator.validate_value!([], build_scope) }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to eq(
                "Attribute 'title' is required but was not provided or is empty"
              )
            end
          )
        end
      end

      context "with empty hash" do
        it "raises validation error", :aggregate_failures do
          expect { validator.validate_value!({}, build_scope) }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to eq(
                "Attribute 'title' is required but was not provided or is empty"
              )
            end
          )
        end
      end

      context "with custom error message" do
        let(:option_schema) { { is: true, message: "Title is mandatory" } }

        it "uses custom message" do
          expect { validator.validate_value!(nil, build_scope) }.to(
            raise_error(Treaty::Exceptions::Validation, "Title is mandatory")
          )
        end
      end
    end

    context "when required: false" do
      let(:option_schema) { { is: false, message: nil } }

      it "accepts nil" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "accepts an empty string" do
        expect { validator.validate_value!("", build_scope) }.not_to raise_error
      end

      it "accepts an empty array" do
        expect { validator.validate_value!([], build_scope) }.not_to raise_error
      end

      it "accepts an empty hash" do
        expect { validator.validate_value!({}, build_scope) }.not_to raise_error
      end

      it "accepts a string" do
        expect { validator.validate_value!("hello", build_scope) }.not_to raise_error
      end
    end

    context "when option_schema is nil" do
      let(:option_schema) { nil }

      it "accepts nil, as if it were optional" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "accepts an empty string" do
        expect { validator.validate_value!("", build_scope) }.not_to raise_error
      end
    end

    describe "values that look empty" do
      let(:option_schema) { { is: true, message: nil } }

      it "accepts a string of spaces" do
        expect { validator.validate_value!("   ", build_scope) }.not_to raise_error
      end

      it "accepts false" do
        expect { validator.validate_value!(false, build_scope) }.not_to raise_error
      end

      it "accepts 0" do
        expect { validator.validate_value!(0, build_scope) }.not_to raise_error
      end

      it "accepts 0.0" do
        expect { validator.validate_value!(0.0, build_scope) }.not_to raise_error
      end
    end
  end

  describe "forms" do
    {
      "the helper :required" => proc { string :title, :required },
      "required: true" => proc { string :title, required: true },
      "required: { is: true }" => proc { string :title, required: { is: true } }
    }.each do |form, declaration|
      it "makes an attribute of a request required by #{form}" do
        expect(build_contract(request: declaration)).to reject_request({ title: nil }).naming(:title)
      end

      it "makes an attribute of a response required by #{form}" do
        expect(build_contract(response: declaration)).to reject_response({ title: nil }).naming(:title)
      end
    end
  end

  describe "a required attribute" do
    it_behaves_like "an option on every level", :string, { required: true },
                    passes: { "Hello" => "Hello" }, rejects: [nil, ""]
    it_behaves_like "an option on every level", :string, { required: true },
                    rejects: [LevelCatalog::ABSENT], levels: LevelCatalog.names - [:self]
  end

  describe "an optional attribute" do
    it_behaves_like "an option on every level", :string, { required: false }, passes: { "" => "", nil => nil }

    describe "with an empty array and an empty hash" do
      let(:declaration) do
        proc do
          array(:tags, :optional) { string :_self }
          object :meta, :optional, type: Hash
        end
      end

      it "passes them to the service" do
        expect(build_contract(request: declaration).request({ tags: [], meta: {} })).to eq(tags: [], meta: {})
      end

      it "returns them to the client" do
        expect(build_contract(response: declaration).respond({ tags: [], meta: {} })).to eq(tags: [], meta: {})
      end
    end

    describe "with an empty hash and a required attribute inside" do
      let(:declaration) { proc { object(:post, :optional) { string :title, :required } } }

      it "is rejected in a request because of the inner attribute" do
        expect(build_contract(request: declaration))
          .to reject_request({ post: {} }).with_message(a_string_matching(/title'/))
      end

      it "is rejected in a response because of the inner attribute" do
        expect(build_contract(response: declaration))
          .to reject_response({ post: {} }).with_message(a_string_matching(/title'/))
      end
    end
  end

  describe "an attribute of an entity without the option" do
    it_behaves_like "an option on every level", :string, {},
                    passes: { "Hello" => "Hello" }, rejects: [nil, ""], entity: true
    it_behaves_like "an option on every level", :string, {},
                    rejects: [LevelCatalog::ABSENT], levels: LevelCatalog.names - [:self], entity: true

    describe "of a type with attributes" do
      let(:entity) do
        define_entity do
          array(:tags) { string :_self }
          object(:meta) { string :kind, :optional }
        end
      end

      {
        tags: { tags: [], meta: { kind: "note" } },
        meta: { tags: ["ruby"], meta: {} }
      }.each do |empty, data|
        it "is rejected in a request if #{empty} is empty" do
          expect(build_contract(request: entity)).to reject_request(data).naming(empty)
        end

        it "is rejected in a response if #{empty} is empty" do
          expect(build_contract(response: entity)).to reject_response(data).naming(empty)
        end
      end
    end
  end

  describe "an object of the application whose empty? returns true" do
    it "is filled" do
      tag = Class.new { def empty? = true }.new
      object_validator = described_class.new(
        attribute_name: :tag, attribute_path: "tag", attribute_type: :object, option_schema: { is: true, message: nil }
      )

      expect { object_validator.validate_value!(tag, build_scope) }.not_to raise_error
    end
  end
end
