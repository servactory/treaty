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

  describe ".match?" do
    {
      integer: [1, "1"],
      string: ["Hello", :hello],
      boolean: [false, "false"],
      object: [{}, []],
      array: [[], {}],
      date: [Date.new(2025, 1, 15), DateTime.new(2025, 1, 15)],
      time: [Time.utc(2025, 1, 15).in_time_zone("Asia/Tokyo"), Date.new(2025, 1, 15)],
      datetime: [DateTime.new(2025, 1, 15), Date.new(2025, 1, 15)]
    }.each do |type, (accepted, rejected)|
      it "accepts #{accepted.inspect}, but not #{rejected.inspect} and nil for #{type}", :aggregate_failures do
        expect(described_class.match?(type, accepted)).to be(true)
        expect(described_class.match?(type, rejected)).to be(false)
        expect(described_class.match?(type, nil)).to be(false)
      end
    end
  end

  describe "the type of a declaration" do
    it_behaves_like "an option on every level", :integer, {}, passes: { 1 => 1 }, rejects: ["1"]
    it_behaves_like "an option on every level", :object, {},
                    passes: { { title: "Hello" } => { title: "Hello" } }, rejects: ["Hello"]
    it_behaves_like "an option on every level", :array, {}, passes: { ["ruby"] => ["ruby"] }, rejects: ["ruby"]
    it_behaves_like "an option on every level", :integer, {}, passes: { 1 => 1 }, rejects: ["1"], entity: true
  end

  describe "type: { message: }" do
    TypeCatalog.types.each do |type|
      it_behaves_like "an option on every level", type, { type: { message: "Own text" }, required: false },
                      rejects: [TypeCatalog.fetch(type).invalid.first], message: "Own text"
    end

    it "still accepts a value of the type" do
      declaration = proc { integer :age, type: { message: "Own text" } }

      expect(build_contract(request: declaration).request({ age: 30 })).to eq(age: 30)
    end

    it "is shown together with the type" do
      entity = define_entity { integer :age, type: { message: "Own text" } }

      expect(entity.info.attributes.dig(:age, :options, :type)).to eq(is: :integer, message: "Own text")
    end
  end

  { "type: Hash" => Hash, "type: { is: Hash }" => { is: Hash } }.each do |form, type|
    describe form do
      let(:any_hash) { { "source" => "import", nested: { ids: [1, nil] } } }

      describe "without a block" do
        let(:declaration) { proc { object :settings, type: } }

        it "passes any hash to the service as it is" do
          expect(build_contract(request: declaration).request({ settings: any_hash })).to eq(settings: any_hash)
        end

        it "returns any hash to the client as it is" do
          expect(build_contract(response: declaration).respond({ settings: any_hash })).to eq(settings: any_hash)
        end

        it "rejects another class in a request" do
          expect(build_contract(request: declaration)).to reject_request({ settings: [any_hash] }).naming(:settings)
        end

        it "rejects another class in a response" do
          expect(build_contract(response: declaration)).to reject_response({ settings: [any_hash] }).naming(:settings)
        end
      end

      describe "with a block" do
        let(:declaration) { proc { object(:settings, type:) { string :theme } } }
        let(:sent) { { settings: { theme: "dark", admin: true } } }

        it "passes the attributes of the block to the service" do
          expect(build_contract(request: declaration).request(sent)).to eq(settings: { theme: "dark" })
        end

        it "returns the attributes of the block to the client" do
          expect(build_contract(response: declaration).respond(sent)).to eq(settings: { theme: "dark" })
        end
      end

      describe "for the elements of an array" do
        let(:declaration) { proc { array(:rows) { object :_self, type: } } }
        let(:rows) { [any_hash, { title: "Hello" }] }

        it "passes any hashes to the service as they are" do
          expect(build_contract(request: declaration).request({ rows: })).to eq(rows:)
        end

        it "returns any hashes to the client as they are" do
          expect(build_contract(response: declaration).respond({ rows: })).to eq(rows:)
        end

        it "rejects another class in a request" do
          expect(build_contract(request: declaration)).to reject_request({ rows: [any_hash, "Hello"] })
        end

        it "rejects another class in a response" do
          expect(build_contract(response: declaration)).to reject_response({ rows: [any_hash, "Hello"] })
        end
      end
    end
  end

  describe "type: Hash with a model from a service" do
    let(:account) do
      stub_const("Account", Class.new do
        include ActiveModel::Model

        attr_accessor :title
      end).new(title: "Hello")
    end

    {
      "without a block" => proc { object :post, type: Hash },
      "with a block" => proc { object(:post, type: Hash) { string :title } }
    }.each do |form, declaration|
      it "is rejected #{form}" do
        expect(build_contract(response: declaration))
          .to reject_response({ post: account })
          .with_message("TestTreaty, version 1, response: Attribute 'post' must be a Hash (object), got Account")
      end
    end
  end

  describe "the class of an object from a service" do
    let(:account_class) { stub_const("Account", Struct.new(:title)) }
    let(:other_class) { stub_const("User", Struct.new(:title)) }
    let(:contract) do
      type = account_class

      build_contract(response: proc { object(:post, type:) { string :title } })
    end

    def raise_mismatch(text)
      raise_with_status(Treaty::Exceptions::Execution, 500, "TestTreaty, version 1, response: #{text}")
    end

    it "accepts the class itself and its subclass", :aggregate_failures do
      expect(contract.respond({ post: account_class.new("Hello") })).to eq(post: { title: "Hello" })
      expect(contract.respond({ post: Class.new(account_class).new("Hello") })).to eq(post: { title: "Hello" })
    end

    it "rejects another class" do
      expect { contract.respond({ post: other_class.new("Hello") }) }
        .to raise_mismatch("Attribute 'post' must be Account, got User")
    end

    [{ title: "Hello" }, { title: "Hello" }.with_indifferent_access].each do |hash|
      it "rejects a hash, #{hash.class}" do
        expect { contract.respond({ post: hash }) }.to raise_mismatch("Attribute 'post' must be Account, got Hash")
      end
    end

    it "rejects a value without fields" do
      expect { contract.respond({ post: "Hello" }) }.to raise_mismatch("Attribute 'post' must be Account, got String")
    end

    it "is checked in every element of an array", :aggregate_failures do
      type = account_class
      contract = build_contract(response: proc { array(:posts) { object(:_self, type:) { string :title } } })
      account = account_class.new("Hello")

      expect(contract.respond({ posts: [account, account] })).to eq(posts: [{ title: "Hello" }, { title: "Hello" }])
      expect { contract.respond({ posts: [account, other_class.new("Hello")] }) }
        .to raise_mismatch("Attribute 'posts[1]' must be Account, got User")
    end

    it "can be a module", :aggregate_failures do
      type = stub_const("Publishable", Module.new)
      account_class.include(type)
      contract = build_contract(response: proc { object(:post, type:) { string :title } })

      expect(contract.respond({ post: account_class.new("Hello") })).to eq(post: { title: "Hello" })
      expect { contract.respond({ post: other_class.new("Hello") }) }
        .to raise_mismatch("Attribute 'post' must be Publishable, got User")
    end

    it "can be a subclass of Hash", :aggregate_failures do
      type = stub_const("Settings", Class.new(Hash))
      contract = build_contract(response: proc { object(:post, type:) { string :title } })

      expect(contract.respond({ post: type[title: "Hello"] })).to eq(post: { title: "Hello" })
      expect { contract.respond({ post: { title: "Hello" } }) }
        .to raise_mismatch("Attribute 'post' must be Settings, got Hash")
    end

    it "gives message: both classes" do
      type = { is: account_class, message: ->(expected_type:, actual_type:) { [expected_type, actual_type].inspect } }
      contract = build_contract(response: proc { object(:post, type:) { string :title } })

      expect { contract.respond({ post: other_class.new("Hello") }) }.to raise_mismatch("[Account, User]")
    end

    it "names a class without a name as well" do
      model = Struct.new(:title)

      expect { contract.respond({ post: model.new("Hello") }) }
        .to raise_mismatch("Attribute 'post' must be Account, got #{model}")
    end
  end

  describe "the type array" do
    it_behaves_like "a type", :array

    describe "null among the elements" do
      it "stays in its place if the element is optional" do
        contract = build_contract(request: proc { array(:tags) { string :_self, :optional } })

        expect(contract.request({ tags: ["ruby", nil, "rails"] })).to eq(tags: ["ruby", nil, "rails"])
      end

      it "is rejected if the element is required" do
        contract = build_contract(request: proc { array(:tags) { string :_self, :required } })

        expect(contract).to reject_request({ tags: ["ruby", nil] })
      end

      it "is rejected if the element has attributes" do
        contract = build_contract(request: proc { array(:posts) { string :title, :optional } })

        expect(contract).to reject_request({ posts: [{ title: "Hello" }, nil] })
      end
    end

    describe "array of arrays" do
      let(:contract) { build_contract(request: proc { array(:matrix) { array(:_self) { integer :_self } } }) }

      it "passes to the service" do
        expect(contract.request({ matrix: [[1, 2], [3]] })).to eq(matrix: [[1, 2], [3]])
      end

      it "is rejected if an inner element is of a wrong class" do
        expect(contract).to reject_request({ matrix: [[1, 2], ["3"]] })
      end
    end
  end

  describe "the type boolean" do
    it_behaves_like "a type", :boolean

    it "takes false for a required attribute as a value" do
      contract = build_contract(
        request: proc { boolean :published, :required },
        response: proc { boolean :published, :required }
      )

      result = contract.call(params: { published: false }, returns: { published: false })

      expect([contract.calls, result.data]).to eq([[{ published: false }], { published: false }])
    end
  end

  describe "the type date" do
    it_behaves_like "a type", :date
  end

  describe "the type datetime" do
    it_behaves_like "a type", :datetime

    it "takes a time with a zone, such as Time.current" do
      starts_at = Time.utc(2025, 1, 15, 10, 30).in_time_zone("Asia/Tokyo")
      contract = build_contract(response: proc { datetime :starts_at })

      expect(contract.respond({ starts_at: })).to eq(starts_at:)
    end
  end

  describe "the type integer" do
    it_behaves_like "a type", :integer

    { "0" => 0, "a negative number" => -5 }.each do |title, number|
      it "takes #{title} for a required attribute as a value" do
        contract = build_contract(
          request: proc { integer :balance, :required },
          response: proc { integer :balance, :required }
        )

        result = contract.call(params: { balance: number }, returns: { balance: number })

        expect([contract.calls, result.data]).to eq([[{ balance: number }], { balance: number }])
      end
    end
  end

  describe "the type object" do
    it_behaves_like "a type", :object
  end

  describe "the type string" do
    it_behaves_like "a type", :string

    it "takes a space for a required attribute as a value" do
      contract = build_contract(
        request: proc { string :title, :required },
        response: proc { string :title, :required }
      )

      result = contract.call(params: { title: " " }, returns: { title: " " })

      expect([contract.calls, result.data]).to eq([[{ title: " " }], { title: " " }])
    end

    it "rejects an uploaded file" do
      contract = build_contract(request: proc { string :avatar })
      file = ActionDispatch::Http::UploadedFile.new(tempfile: StringIO.new("content"), filename: "avatar.png")

      expect(contract).to reject_request({ avatar: file }).naming(:avatar)
    end

    describe "with params of a controller in place of a string" do
      it "calls them a Hash" do
        contract = build_contract(request: proc { string :title })

        expect(contract).to reject_request(ActionController::Parameters.new({ title: { text: "Hello" } }))
          .with_message("Attribute 'title' must be a String, got Hash")
      end

      it "gives the message their own class" do
        string_validator = described_class.new(
          attribute_name: :title,
          attribute_path: "title",
          attribute_type: :string,
          option_schema: { message: ->(actual_type:, **) { "Got #{actual_type}" } }
        )

        expect { string_validator.validate_value!({ text: "Hello" }.with_indifferent_access, build_scope) }
          .to raise_error(Treaty::Exceptions::Validation, "Got ActiveSupport::HashWithIndifferentAccess")
      end
    end
  end

  describe "the type time" do
    it_behaves_like "a type", :time

    it "takes a time with a zone and keeps the zone" do
      contract = build_contract(
        request: proc { time :starts_at },
        response: proc { time :starts_at }
      )
      starts_at = Time.utc(2025, 1, 15, 10, 30).in_time_zone("Asia/Tokyo")

      result = contract.call(params: { starts_at: }, returns: { starts_at: })

      expect([contract.calls.last, result.data].map { |data| data[:starts_at].iso8601 })
        .to eq(["2025-01-15T19:30:00+09:00", "2025-01-15T19:30:00+09:00"])
    end
  end
end
