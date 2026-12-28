# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Validators::TypeValidator do
  subject(:validator) do
    described_class.new(
      attribute_name:,
      attribute_path: attribute_name.to_s,
      attribute_type:,
      option_schema: nil
    )
  end

  let(:attribute_name) { :test_attribute }

  describe "#validate_schema!" do
    context "with allowed type :integer" do
      let(:attribute_type) { :integer }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end

    context "with allowed type :string" do
      let(:attribute_type) { :string }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end

    context "with allowed type :boolean" do
      let(:attribute_type) { :boolean }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end

    context "with allowed type :object" do
      let(:attribute_type) { :object }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end

    context "with allowed type :array" do
      let(:attribute_type) { :array }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end

    context "with allowed type :date" do
      let(:attribute_type) { :date }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end

    context "with allowed type :time" do
      let(:attribute_type) { :time }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end

    context "with allowed type :datetime" do
      let(:attribute_type) { :datetime }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end

    context "with unknown type :unknown" do
      let(:attribute_type) { :unknown }

      it "raises Definition that names the type and the attribute", :aggregate_failures do
        expect { validator.validate_schema! }.to(
          raise_error(Treaty::Exceptions::Definition) do |exception|
            expect(exception.message).to include("unknown")
            expect(exception.message).to include("test_attribute")
          end
        )
      end
    end
  end

  describe "#validate_value!" do
    context "with type :integer" do
      let(:attribute_type) { :integer }

      it "accepts Integer value" do
        expect { validator.validate_value!(123, build_scope) }.not_to raise_error
      end

      it "accepts negative Integer" do
        expect { validator.validate_value!(-456, build_scope) }.not_to raise_error
      end

      it "accepts zero" do
        expect { validator.validate_value!(0, build_scope) }.not_to raise_error
      end

      it "accepts nil (handled by RequiredValidator)" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects String", :aggregate_failures do
        expect { validator.validate_value!("123", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("String")
          end
        )
      end

      it "rejects Float", :aggregate_failures do
        expect { validator.validate_value!(123.45, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("Float")
          end
        )
      end
    end

    context "with type :string" do
      let(:attribute_type) { :string }

      it "accepts String value" do
        expect { validator.validate_value!("hello", build_scope) }.not_to raise_error
      end

      it "accepts empty String" do
        expect { validator.validate_value!("", build_scope) }.not_to raise_error
      end

      it "accepts nil (handled by RequiredValidator)" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects Integer", :aggregate_failures do
        expect { validator.validate_value!(123, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("Integer")
          end
        )
      end

      it "rejects Symbol", :aggregate_failures do
        expect { validator.validate_value!(:symbol, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("Symbol")
          end
        )
      end
    end

    context "with type :boolean" do
      let(:attribute_type) { :boolean }

      it "accepts true" do
        expect { validator.validate_value!(true, build_scope) }.not_to raise_error
      end

      it "accepts false" do
        expect { validator.validate_value!(false, build_scope) }.not_to raise_error
      end

      it "accepts nil (handled by RequiredValidator)" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects Integer 1", :aggregate_failures do
        expect { validator.validate_value!(1, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("Integer")
          end
        )
      end

      it "rejects Integer 0", :aggregate_failures do
        expect { validator.validate_value!(0, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("Integer")
          end
        )
      end

      it "rejects String 'true'", :aggregate_failures do
        expect { validator.validate_value!("true", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("String")
          end
        )
      end
    end

    context "with type :object" do
      let(:attribute_type) { :object }

      it "accepts Hash value" do
        expect { validator.validate_value!({ key: "value" }, build_scope) }.not_to raise_error
      end

      it "accepts empty Hash" do
        expect { validator.validate_value!({}, build_scope) }.not_to raise_error
      end

      it "accepts nil (handled by RequiredValidator)" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects Array", :aggregate_failures do
        expect { validator.validate_value!([1, 2, 3], build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("Array")
          end
        )
      end

      it "rejects String", :aggregate_failures do
        expect { validator.validate_value!("{}", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("String")
          end
        )
      end
    end

    context "with type :array" do
      let(:attribute_type) { :array }

      it "accepts Array value" do
        expect { validator.validate_value!([1, 2, 3], build_scope) }.not_to raise_error
      end

      it "accepts empty Array" do
        expect { validator.validate_value!([], build_scope) }.not_to raise_error
      end

      it "accepts nil (handled by RequiredValidator)" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects Hash", :aggregate_failures do
        expect { validator.validate_value!({ key: "value" }, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("Hash")
          end
        )
      end

      it "rejects String", :aggregate_failures do
        expect { validator.validate_value!("[]", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("String")
          end
        )
      end
    end

    context "with type :date" do
      let(:attribute_type) { :date }

      it "accepts Date value" do
        expect { validator.validate_value!(Date.today, build_scope) }.not_to raise_error
      end

      it "accepts nil (handled by RequiredValidator)" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects DateTime", :aggregate_failures do
        expect { validator.validate_value!(DateTime.current, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("DateTime")
          end
        )
      end

      it "rejects Time", :aggregate_failures do
        expect { validator.validate_value!(Time.current, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("Time")
          end
        )
      end

      it "rejects String", :aggregate_failures do
        expect { validator.validate_value!("2025-01-15", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("String")
          end
        )
      end

      it "rejects Integer", :aggregate_failures do
        expect { validator.validate_value!(1_673_788_800, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("Integer")
          end
        )
      end
    end

    context "with type :time" do
      let(:attribute_type) { :time }

      it "accepts Time value" do
        expect { validator.validate_value!(Time.current, build_scope) }.not_to raise_error
      end

      it "accepts nil (handled by RequiredValidator)" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects DateTime", :aggregate_failures do
        expect { validator.validate_value!(DateTime.current, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("DateTime")
          end
        )
      end

      it "rejects Date", :aggregate_failures do
        expect { validator.validate_value!(Date.today, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("Date")
          end
        )
      end

      it "rejects String", :aggregate_failures do
        expect { validator.validate_value!("10:30:00", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("String")
          end
        )
      end

      it "rejects Integer", :aggregate_failures do
        expect { validator.validate_value!(1_673_788_800, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("Integer")
          end
        )
      end
    end

    context "with type :datetime" do
      let(:attribute_type) { :datetime }

      it "accepts DateTime value" do
        expect { validator.validate_value!(DateTime.current, build_scope) }.not_to raise_error
      end

      it "accepts nil (handled by RequiredValidator)" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "accepts a time with a zone" do
        expect { validator.validate_value!(Time.current, build_scope) }.not_to raise_error
      end

      it "rejects Date", :aggregate_failures do
        expect { validator.validate_value!(Date.today, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("Date")
          end
        )
      end

      it "rejects String", :aggregate_failures do
        expect { validator.validate_value!("2025-01-15", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("String")
          end
        )
      end

      it "rejects Integer", :aggregate_failures do
        expect { validator.validate_value!(1_673_788_800, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("test_attribute")
            expect(exception.message).to include("Integer")
          end
        )
      end
    end

    context "with a hash of Rails" do
      let(:attribute_type) { :string }

      it "names it Hash in the message" do
        expect { validator.validate_value!({ name: "Ann" }.with_indifferent_access, build_scope) }.to raise_error(
          Treaty::Exceptions::Validation,
          "Attribute 'test_attribute' must be a String, got Hash"
        )
      end
    end
  end

  describe "the type of a declaration" do
    it_behaves_like "an option on every level", :integer, {}, passes: { 1 => 1 }, rejects: ["1"]

    TypeCatalog.types.each do |type|
      describe type.to_s do
        it_behaves_like "a type", type
      end
    end

    it "calls params of a controller a Hash" do
      contract = build_contract(request: proc { string :title })

      expect(contract).to reject_request(ActionController::Parameters.new({ title: { text: "Hello" } }))
        .with_message("Attribute 'title' must be a String, got Hash")
    end
  end

  describe "type: { message: }" do
    it_behaves_like "an option", :integer, { type: { message: "Own text" } }, rejects: ["1"], message: "Own text"

    it "is shown together with the type" do
      entity = define_entity { integer :age, type: { message: "Own text" } }

      expect(entity.info.attributes.dig(:age, :options, :type)).to eq(is: :integer, message: "Own text")
    end
  end

  describe "type: Hash" do
    let(:any_hash) { { "source" => "import", nested: { ids: [1, nil] } } }

    it "passes any hash as it is, also as an element of an array" do
      contract = build_contract(
        request: proc do
          object :settings, type: Hash
          array(:rows) { object :_self, type: { is: Hash } }
        end
      )
      sent = { settings: any_hash, rows: [any_hash, { title: "Hello" }] }

      expect(contract.request(sent)).to eq(sent)
    end

    it "rejects another class" do
      contract = build_contract(request: proc { object :settings, type: Hash })

      expect(contract).to reject_request({ settings: [any_hash] })
        .with_message("Attribute 'settings' must be a Hash (object), got Array")
    end

    it "passes only the attributes of its block if there is one" do
      contract = build_contract(request: proc { object(:settings, type: Hash) { string :theme } })

      expect(contract.request({ settings: { theme: "dark", admin: true } })).to eq(settings: { theme: "dark" })
    end

    it "rejects a model from a service" do
      account = build_account(Struct.new(:title))

      expect(build_contract(response: proc { object :post, type: Hash }))
        .to reject_response({ post: account })
        .with_message("TestTreaty, version 1, response: Attribute 'post' must be a Hash (object), got Account")
    end
  end

  describe "the class of an object from a service" do
    let(:account_class) { stub_const("Account", Struct.new(:title)) }
    let(:contract) do
      type = account_class

      build_contract(response: proc { object(:post, type:) { string :title } })
    end

    it "accepts the class itself and its subclass", :aggregate_failures do
      expect(contract.respond({ post: account_class.new("Hello") })).to eq(post: { title: "Hello" })
      expect(contract.respond({ post: Class.new(account_class).new("Hello") })).to eq(post: { title: "Hello" })
    end

    it "rejects another class and a hash", :aggregate_failures do
      text = "TestTreaty, version 1, response: Attribute 'post' must be Account, got"
      user = stub_const("User", Struct.new(:title)).new("Hello")

      expect(contract).to reject_response({ post: user }).with_message("#{text} User")
      expect(contract).to reject_response({ post: { title: "Hello" } }).with_message("#{text} Hash")
    end

    it "is given to message: together with the value and its class" do
      user = stub_const("User", Struct.new(:title)).new("Hello")
      message = ->(value:, expected_type:, actual_type:) { "#{value.title} #{expected_type} #{actual_type}" }
      type = { is: account_class, message: }
      contract = build_contract(response: proc { object(:post, type:) { string :title } })

      expect(contract).to reject_response({ post: user })
        .with_message("TestTreaty, version 1, response: Hello Account User")
    end

    it "can be a module" do
      type = stub_const("Publishable", Module.new)
      account_class.include(type)
      contract = build_contract(response: proc { object(:post, type:) { string :title } })

      expect(contract.respond({ post: account_class.new("Hello") })).to eq(post: { title: "Hello" })
    end
  end

  describe "null among the elements of an array" do
    it "stays in its place if the element is optional" do
      contract = build_contract(request: proc { array(:tags) { string :_self, :optional } })

      expect(contract.request({ tags: ["ruby", nil, "rails"] })).to eq(tags: ["ruby", nil, "rails"])
    end

    it "is rejected if the element has attributes" do
      contract = build_contract(request: proc { array(:posts) { string :title, :optional } })

      expect(contract).to reject_request({ posts: [{ title: "Hello" }, nil] })
        .with_message("Attribute 'posts[1]' must be a Hash (object), got NilClass")
    end
  end
end
