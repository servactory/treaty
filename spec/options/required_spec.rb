# frozen_string_literal: true

RSpec.describe "The required option" do # rubocop:disable RSpec/DescribeClass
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
      validator = Treaty::Entity::Attribute::Option::Validators::RequiredValidator.new(
        attribute_name: :tag, attribute_path: "tag", attribute_type: :object, option_schema: { is: true, message: nil }
      )

      expect { validator.validate_value!(tag, build_scope) }.not_to raise_error
    end
  end
end
