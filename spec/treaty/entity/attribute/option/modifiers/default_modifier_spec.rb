# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Modifiers::DefaultModifier do
  subject(:modifier) do
    described_class.new(
      attribute_name: :limit,
      attribute_path: "limit",
      attribute_type: :integer,
      option_schema:
    )
  end

  describe "#validate_schema!" do
    context "with static integer value" do
      let(:option_schema) { { is: 12, message: nil } }

      it "accepts it" do
        expect { modifier.validate_schema! }.not_to raise_error
      end
    end

    context "with static string value" do
      let(:option_schema) { { is: "pending", message: nil } }

      it "accepts it" do
        expect { modifier.validate_schema! }.not_to raise_error
      end
    end

    context "with Proc value" do
      let(:option_schema) { { is: -> { 42 }, message: nil } }

      it "accepts it" do
        expect { modifier.validate_schema! }.not_to raise_error
      end
    end

    context "with nil value" do
      let(:option_schema) { { is: nil, message: nil } }

      it "accepts it" do
        expect { modifier.validate_schema! }.not_to raise_error
      end
    end
  end

  describe "#transform_value" do
    context "when value is nil" do
      context "with static integer default" do
        let(:option_schema) { { is: 12, message: nil } }

        it "returns the default value" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to eq(12)
        end
      end

      context "with static string default" do
        let(:option_schema) { { is: "pending", message: nil } }

        it "returns the default value" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to eq("pending")
        end
      end

      context "with static boolean default (false)" do
        let(:option_schema) { { is: false, message: nil } }

        it "returns the default value" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to be false
        end
      end

      context "with static boolean default (true)" do
        let(:option_schema) { { is: true, message: nil } }

        it "returns the default value" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to be true
        end
      end

      context "with Proc default" do
        let(:option_schema) { { is: -> { 42 }, message: nil } }

        it "calls the Proc and returns its value" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to eq(42)
        end
      end

      context "with Proc that generates dynamic value" do
        let(:time) { Time.new(2025, 2, 21, 0, 0, 0) }
        let(:option_schema) { { is: -> { time }, message: nil } }

        it "calls the Proc and returns dynamic value" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to eq(time)
        end
      end
    end

    context "when Proc raises an error" do
      let(:option_schema) { { is: -> { raise "No settings" }, message: nil } }

      it "raises Treaty::Exceptions::Execution and keeps the error as the cause" do
        expect { modifier.transform_value(nil, build_scope) }.to raise_error(
          an_instance_of(Treaty::Exceptions::Execution).and(
            having_attributes(
              message: be_message_with_place(
                "Default failed for attribute 'limit'. RuntimeError (No settings)", __FILE__
              ),
              cause: having_attributes(message: "No settings")
            )
          )
        )
      end
    end

    context "when Proc raises an error that has a status in Rails" do
      let(:option_schema) { { is: -> { raise ActiveRecord::RecordNotFound, "Couldn't find Plan" }, message: nil } }

      it "raises a rejection with that status" do
        expect { modifier.transform_value(nil, build_scope) }.to raise_error(
          an_instance_of(Treaty::Exceptions::Rejection)
            .and(having_attributes(message: "Request rejected: Not Found", status: 404))
        )
      end
    end

    context "when value is not nil" do
      let(:option_schema) { { is: 12, message: nil } }

      context "with integer value" do
        it "returns the original value" do
          result = modifier.transform_value(5, build_scope)
          expect(result).to eq(5)
        end
      end

      context "with string value" do
        it "returns the original value" do
          result = modifier.transform_value("custom", build_scope)
          expect(result).to eq("custom")
        end
      end

      context "with empty string" do
        it "returns the empty string (not replaced)" do
          result = modifier.transform_value("", build_scope)
          expect(result).to eq("")
        end
      end

      context "with empty array" do
        it "returns the empty array (not replaced)" do
          result = modifier.transform_value([], build_scope)
          expect(result).to eq([])
        end
      end

      context "with empty hash" do
        it "returns the empty hash (not replaced)" do
          result = modifier.transform_value({}, build_scope)
          expect(result).to eq({})
        end
      end

      context "with false value" do
        it "returns false (not replaced)" do
          result = modifier.transform_value(false, build_scope)
          expect(result).to be false
        end
      end

      context "with zero value" do
        it "returns zero (not replaced)" do
          result = modifier.transform_value(0, build_scope)
          expect(result).to eq(0)
        end
      end
    end

    describe "nil as the default and repeated calls" do
      context "when default is nil and value is nil" do
        let(:option_schema) { { is: nil, message: nil } }

        it "returns nil" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to be_nil
        end
      end

      context "when Proc default returns nil" do
        let(:option_schema) { { is: -> {}, message: nil } }

        it "returns nil from Proc" do
          result = modifier.transform_value(nil, build_scope)
          expect(result).to be_nil
        end
      end

      context "when Proc default is called multiple times" do
        let(:counter) { [0] }
        let(:option_schema) { { is: -> { counter[0] += 1 }, message: nil } }

        it "executes the Proc each time", :aggregate_failures do
          expect(modifier.transform_value(nil, build_scope)).to eq(1)
          expect(modifier.transform_value(nil, build_scope)).to eq(2)
          expect(modifier.transform_value(nil, build_scope)).to eq(3)
        end
      end
    end
  end

  {
    "default: value" => "draft",
    "default: { is: value }" => { is: "draft" },
    "default: lambda" => -> { "draft" },
    "default: { is: lambda }" => { is: -> { "draft" } }
  }.each do |form, default|
    describe form do
      it_behaves_like "an option on every level", :string, { default:, required: false },
                      passes: { nil => "draft", "published" => "published" }
      it_behaves_like "an option on every level", :string, { default:, required: false },
                      passes: { nil => "draft", "published" => "published" }, entity: true
      it_behaves_like "an option on every level", :string, { default:, required: false },
                      passes: { LevelCatalog::ABSENT => "draft" }, levels: LevelCatalog.names - [:self]
    end
  end

  describe "with an empty string, false and zero" do
    it_behaves_like "an option on every level", :string, { default: "draft", required: false }, passes: { "" => "" }
    it_behaves_like "an option on every level", :boolean, { default: true, required: false },
                    passes: { false => false }
    it_behaves_like "an option on every level", :integer, { default: 1, required: false }, passes: { 0 => 0 }
  end

  describe "with an empty array and an empty hash" do
    let(:declaration) do
      proc do
        array(:tags, :optional, default: -> { ["ruby"] }) { string :_self }
        object :meta, :optional, type: Hash, default: -> { { kind: "note" } }
      end
    end

    it "passes them to the service" do
      expect(build_contract(request: declaration).request({ tags: [], meta: {} })).to eq(tags: [], meta: {})
    end

    it "returns them to the client" do
      expect(build_contract(response: declaration).respond({ tags: [], meta: {} })).to eq(tags: [], meta: {})
    end
  end

  describe "with a value that can be changed" do
    let(:declaration) do
      proc do
        array(:tags, :optional, default: []) { string :_self }
        object :meta, :optional, type: Hash, default: { kind: +"note", links: [{ rel: "self" }] }
        string :status, :optional, default: +"draft"
      end
    end

    def change(data)
      data[:tags] << "ruby"
      data[:meta][:kind] << "book"
      data[:meta][:links].first[:rel] = "next"
      data[:status] << "ed"
    end

    %i[request response].each do |side|
      it "gives the next #{side} the value from the contract" do
        contract = build_contract(side => declaration)
        change(contract.through(side, {}))

        expect(contract.through(side, {}))
          .to eq(tags: [], meta: { kind: "note", links: [{ rel: "self" }] }, status: "draft")
      end
    end
  end

  describe "with an object of another class" do
    it "gives the same object every time" do
      plan = Struct.new(:name).new("free")
      contract = build_contract(
        request: proc { string :plan, :optional, transform: ->(value:) { value.strip }, default: plan }
      )

      expect(Array.new(2) { contract.request({})[:plan] }).to all(be(plan))
    end
  end

  describe "with a hash" do
    [{ is: 1, other: 2 }, { is: 1, message: "Own text", other: 2 }, { message: "Own text" }, {}].each do |value|
      it "is the hash itself: #{value}" do
        contract = build_contract(request: proc { object :meta, :optional, type: Hash, default: value })

        expect(contract.request({})).to eq(meta: value)
      end
    end

    it "is the full form if there is only message next to the value" do
      default = { is: { kind: "note" }, message: "Own text" }
      contract = build_contract(request: proc { object :meta, :optional, type: Hash, default: })

      expect(contract.request({})).to eq(meta: { kind: "note" })
    end
  end

  describe "with the value false" do
    it_behaves_like "an option on every level", :boolean, { default: false, required: false },
                    passes: { nil => false, true => true }
  end

  describe "with the value nil" do
    it_behaves_like "an option on every level", :string, { default: nil, required: false },
                    passes: { LevelCatalog::ABSENT => nil, nil => nil }, levels: LevelCatalog.names - [:self]
  end

  describe "with a lambda" do
    let(:declaration) do
      calls = 0
      proc { integer :number, :optional, default: -> { calls += 1 } }
    end

    it "calls it on every request" do
      contract = build_contract(request: declaration)

      expect(Array.new(3) { contract.request({ number: nil }) }).to eq([{ number: 1 }, { number: 2 }, { number: 3 }])
    end

    it "calls it on every response" do
      contract = build_contract(response: declaration)

      expect(Array.new(3) { contract.respond({ number: nil }) }).to eq([{ number: 1 }, { number: 2 }, { number: 3 }])
    end
  end

  describe "of a required attribute" do
    { "the value nil" => nil, "a lambda that returns nil" => -> {} }.each do |form, default|
      describe "with #{form}" do
        it_behaves_like "an option on every level", :string,
                        { default:, required: { is: true, message: "Enter a title" } },
                        rejects: [nil], message: "Enter a title"
        it_behaves_like "an option on every level", :string,
                        { default:, required: { is: true, message: "Enter a title" } },
                        rejects: [LevelCatalog::ABSENT], message: "Enter a title",
                        levels: LevelCatalog.names - [:self]
      end
    end
  end

  describe "of a required attribute that was not sent" do
    it_behaves_like "an option on every level", :integer, { default: 1, required: true },
                    passes: { LevelCatalog::ABSENT => 1, nil => 1 }, levels: LevelCatalog.names - [:self]
  end

  describe "of an attribute with a block" do
    let(:fields) do
      proc do
        string :kind
        string :status, default: "draft"
        string :code, if: ->(meta:) { meta[:kind] == "coded" }
      end
    end

    it "goes through the block" do
      fields = self.fields
      contract = build_contract(
        request: proc do
          object(:meta, :optional, default: { kind: "note", admin: true }, &fields)
          array :rows, :optional, default: -> { [{ title: " Hello " }] } do
            string :title, transform: ->(value:) { value.strip }
          end
        end
      )

      expect(contract.request({})).to eq(meta: { kind: "note", status: "draft" }, rows: [{ title: "Hello" }])
    end

    it "goes through the block if transform gave nil" do
      declaration = proc do
        object(:meta, :optional, transform: ->(**) {}, default: { kind: "note" }) do
          string :kind
          string :status, :optional, default: "draft"
        end
      end
      contract = build_contract(request: declaration, response: declaration)
      data = { meta: { kind: "sent" } }

      expect([contract.request(data), contract.respond(data)]).to eq([{ meta: { kind: "note", status: "draft" } }] * 2)
    end

    {
      "an attribute of a wrong type" => [{ kind: 1 }, "Attribute 'meta.kind' must be a String, got Integer"],
      "no value for an attribute whose condition is met" => [
        { kind: "coded" },
        "Attribute 'meta.code' is required but was not provided or is empty"
      ]
    }.each do |title, (default, text)|
      it "raises Definition if it does not match the block: #{title}" do
        fields = self.fields
        contract = build_contract(request: proc { object(:meta, :optional, default:, &fields) })

        expect { contract.request({}) }.to raise_error(
          Treaty::Exceptions::Definition,
          "TestTreaty, version 1: Option 'default' does not match its block. #{text}"
        )
      end
    end
  end

  describe "with a constant of another type" do
    TypeCatalog.types.each do |type|
      TypeCatalog.fetch(type).invalid.each do |value|
        it "is an error for #{type} and #{value.inspect}" do
          block = TypeCatalog.fetch(type).block
          declaration = proc { attribute(:field, type, default: value, &block) }

          expect { build_contract(request: declaration) }.to raise_definition(
            "Option 'default' for attribute 'field' must be a value of type '#{type}'. Got: #{value.class}"
          )
        end
      end
    end

    it "is an error on any level and in the full form", :aggregate_failures do
      expect { build_contract(response: proc { object(:filter) { integer :page, default: { is: "1" } } }) }
        .to raise_definition(
          "Option 'default' for attribute 'filter.page' must be a value of type 'integer'. Got: String"
        )
      expect { define_entity { array(:rows) { integer :page, default: "1" } } }
        .to raise_definition(
          "Option 'default' for attribute 'rows[].page' must be a value of type 'integer'. Got: String"
        )
    end

    it "is an error for an object that is not of the class from type", :aggregate_failures do
      stub_const("Account", Struct.new(:title))

      expect { build_contract(response: proc { object(:post, type: Account, default: {}) { string :title } }) }
        .to raise_definition("Option 'default' for attribute 'post' must be a value of type 'Account'. Got: Hash")
      expect { build_contract(request: proc { object :meta, type: Hash, default: Account.new }) }
        .to raise_definition("Option 'default' for attribute 'meta' must be a value of type 'Hash'. Got: Account")
    end

    { :none => "Symbol", 1.5 => "Float", String => "Class", Kernel => "Module" }.each do |value, shown|
      it "is an error for an object and #{value.inspect}, which has no fields", :aggregate_failures do
        side = proc { object(:post, default: value) { string :title } }
        text = "Option 'default' for attribute 'post' must be a value of type 'object'. Got: #{shown}"

        expect { build_contract(request: side) }.to raise_definition(text)
        expect { build_contract(response: side) }.to raise_definition(text)
      end
    end

    it "calls any hash a Hash" do
      expect { build_contract(request: proc { string :title, default: {}.with_indifferent_access }) }
        .to raise_definition("Option 'default' for attribute 'title' must be a value of type 'string'. Got: Hash")
    end
  end

  describe "with a constant next to cast" do
    it "is an error if it has the type before the cast", :aggregate_failures do
      expect { build_contract(request: proc { string :page, cast: :integer, default: "1" }) }.to raise_definition(
        "Option 'default' for attribute 'page' must be a value of type 'integer', the target of 'cast'. Got: String"
      )
      expect { build_contract(response: proc { object(:post) { date :day, cast: :string, default: Date.new(2025) } }) }
        .to raise_definition(
          "Option 'default' for attribute 'post.day' must be a value of type 'string', the target of 'cast'. Got: Date"
        )
    end

    it "is an error next to transform as well: cast runs after it" do
      declaration = proc { string :page, transform: ->(value:) { value.strip }, cast: :integer, default: "1" }

      expect { build_contract(request: declaration) }.to raise_definition(
        "Option 'default' for attribute 'page' must be a value of type 'integer', the target of 'cast'. Got: String"
      )
    end

    it "is not compared with in and format, which check the value before the cast" do
      contract = build_contract(
        request: proc do
          string :page, :optional, cast: :integer, in: %w[10 20], default: 30
          string :day, :optional, cast: :date, format: :date, default: Date.new(2025, 1, 15)
        end
      )

      expect(contract.request({ page: nil, day: nil })).to eq(page: 30, day: Date.new(2025, 1, 15))
    end
  end

  describe "with a constant that the attribute itself would reject" do
    it "is an error if it is not in the list", :aggregate_failures do
      expect { build_contract(request: proc { string :status, in: %w[draft published], default: "x" }) }
        .to raise_definition("Option 'default' for attribute 'status' must be one of: draft, published. Got: 'x'")
      expect { build_contract(request: proc { array(:ids, in: [[1, 2]], default: [1]) { integer :_self } }) }
        .to raise_definition("Option 'default' for attribute 'ids' must be one of: [1, 2]. Got: '[1]'")
    end

    it "is an error if it has another format" do
      expect { build_contract(request: proc { object(:author) { string :email, format: :email, default: "nobody" } }) }
        .to raise_definition("Option 'default' for attribute 'author.email' has invalid email format. Got: 'nobody'")
    end

    it "shows bytes of another format next to a name that is not ASCII" do
      expect { build_contract(request: proc { string :"адрес почты", format: :email, default: "\xFF\xFE".b }) }
        .to raise_definition(
          "Option 'default' for attribute 'адрес почты' has invalid email format. Got: '\uFFFD\uFFFD'"
        )
    end

    it "names the type before the list and the list before the format", :aggregate_failures do
      options = { in: %w[ann@example.com], format: :email }

      expect { build_contract(request: proc { string :email, default: 1, **options }) }
        .to raise_definition("Option 'default' for attribute 'email' must be a value of type 'string'. Got: Integer")
      expect { build_contract(request: proc { string :email, default: "nobody", **options }) }
        .to raise_definition("Option 'default' for attribute 'email' must be one of: ann@example.com. Got: 'nobody'")
    end

    it "allows an empty string next to format, which does not check it" do
      contract = build_contract(request: proc { string :email, :optional, format: :email, default: "" })

      expect(contract.request({ email: nil })).to eq(email: "")
    end
  end

  describe "with a constant that suits the attribute" do
    TypeCatalog.types.each do |type|
      TypeCatalog.fetch(type).valid.each do |value|
        it "is allowed for #{type} and #{value.inspect}" do
          block = TypeCatalog.fetch(type).block
          contract = build_contract(request: proc { attribute(:field, type, :optional, default: value, &block) })

          expect(contract.request({ field: nil })).to eq(field: value)
        end
      end
    end

    it "allows a model and a collection, which a response accepts" do
      post = Struct.new(:title).new("Hello")
      tags = Class.new { def to_ary = %w[ruby] }.new
      contract = build_contract(
        response: proc do
          object(:post, default: post) { string :title }
          array(:tags, default: tags) { string :_self }
        end
      )

      expect(contract.respond({})).to eq(post: { title: "Hello" }, tags: %w[ruby])
    end
  end

  it "allows nil next to in, format and cast" do
    contract = build_contract(
      request: proc do
        string :status, :optional, in: %w[draft], default: nil
        string :email, :optional, format: :email, default: nil
        string :page, :optional, cast: :integer, default: nil
      end
    )

    expect(contract.request({})).to eq(status: nil, email: nil, page: nil)
  end

  it "does not check what a lambda is going to return" do
    contract = build_contract(request: proc { string :status, :optional, in: %w[draft], default: -> { 1 } })

    expect(contract.request({})).to eq(status: 1)
  end

  it "does not call a lambda until a request comes", :aggregate_failures do
    calls = 0
    contract = build_contract(
      request: proc { integer :page, :optional, default: -> { calls += 1 } }
    )

    expect(calls).to eq(0)
    expect(contract.request({ page: nil })).to eq(page: 1)
  end

  it "allows a constant of another type next to transform" do
    contract = build_contract(
      request: proc { string :tags, :optional, transform: ->(value:) { value.split(",") }, default: %w[ruby] }
    )

    expect([{ tags: "ruby,rails" }, { tags: nil }].map { |params| contract.request(params) })
      .to eq([{ tags: %w[ruby rails] }, { tags: %w[ruby] }])
  end
end
