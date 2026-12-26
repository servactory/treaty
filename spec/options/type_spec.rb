# frozen_string_literal: true

RSpec.describe "The type option" do # rubocop:disable RSpec/DescribeClass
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
end
