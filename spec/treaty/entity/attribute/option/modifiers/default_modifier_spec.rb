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

  describe "in a contract" do
    it_behaves_like "an option on every level", :string, { default: "draft", required: false },
                    passes: { nil => "draft", "published" => "published" }
    it_behaves_like "an option on every level", :string, { default: "draft", required: false },
                    passes: { LevelCatalog::ABSENT => "draft" }, levels: LevelCatalog.names - [:self]
  end

  describe "of a required attribute that was not sent" do
    it "takes its place" do
      contract = build_contract(request: proc { integer :page, :required, default: 1 })

      expect(contract.request({})).to eq(page: 1)
    end

    { "nil" => nil, "a lambda that returns nil" => -> {} }.each do |title, default|
      it "does not take its place if it is #{title}" do
        contract = build_contract(request: proc { string :title, :required, default: })

        expect(contract).to reject_request({}).naming(:title)
      end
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

    it "gives the next request the value from the contract" do
      contract = build_contract(request: declaration)
      contract.request({}).then do |data|
        data[:tags] << "ruby"
        data[:meta][:kind] << "book"
        data[:meta][:links].first[:rel] = "next"
        data[:status] << "ed"
      end

      expect(contract.request({}))
        .to eq(tags: [], meta: { kind: "note", links: [{ rel: "self" }] }, status: "draft")
    end
  end

  it "takes a hash with keys of its own for the value" do
    contract = build_contract(request: proc { object :meta, :optional, type: Hash, default: { is: 1, other: 2 } })

    expect(contract.request({})).to eq(meta: { is: 1, other: 2 })
  end

  describe "of an attribute with a block" do
    it "goes through the block" do
      contract = build_contract(
        request: proc do
          object :meta, :optional, default: { kind: "note", admin: true } do
            string :kind
            string :status, default: "draft"
          end
          array :rows, :optional, default: -> { [{ title: " Hello " }] } do
            string :title, transform: ->(value:) { value.strip }
          end
        end
      )

      expect(contract.request({})).to eq(meta: { kind: "note", status: "draft" }, rows: [{ title: "Hello" }])
    end

    it "goes through the block if transform gave nil" do
      contract = build_contract(
        request: proc do
          object :meta, :optional, transform: ->(**) {}, default: { kind: "note" } do
            string :kind
            string :status, default: "draft"
          end
        end
      )

      expect(contract.request({ meta: { kind: "sent", status: "sent" } }))
        .to eq(meta: { kind: "note", status: "draft" })
    end
  end

  describe "with a constant that does not suit the attribute" do
    it "is an error if the type is another one", :aggregate_failures do
      expect { build_contract(request: proc { integer :page, default: "1" }) }
        .to raise_definition("Option 'default' for attribute 'page' must be a value of type 'integer'. Got: String")
      expect { build_contract(request: proc { object(:post, default: :none) { string :title } }) }
        .to raise_definition("Option 'default' for attribute 'post' must be a value of type 'object'. Got: Symbol")
    end

    it "is an error for an object that is not of the class from type" do
      stub_const("Account", Struct.new(:title))

      expect { build_contract(response: proc { object(:post, type: Account, default: {}) { string :title } }) }
        .to raise_definition("Option 'default' for attribute 'post' must be a value of type 'Account'. Got: Hash")
    end

    it "is an error if it is not in the list" do
      expect { build_contract(request: proc { string :status, in: %w[draft published], default: "x" }) }
        .to raise_definition("Option 'default' for attribute 'status' must be one of: draft, published. Got: 'x'")
    end

    it "is an error if it has another format" do
      expect { build_contract(request: proc { string :email, format: :email, default: "nobody" }) }
        .to raise_definition("Option 'default' for attribute 'email' has invalid email format. Got: 'nobody'")
    end

    it "is an error if it is not of the type that cast gives, also next to transform", :aggregate_failures do
      text = "Option 'default' for attribute 'page' must be a value of type 'integer', the target of 'cast'. " \
             "Got: String"

      [{}, { transform: ->(value:) { value.strip } }].each do |options|
        expect { build_contract(request: proc { string :page, **options, cast: :integer, default: "1" }) }
          .to raise_definition(text)
      end
    end
  end

  describe "with a constant that suits the attribute" do
    it "is not compared with in and format next to cast, which runs after them" do
      contract = build_contract(
        request: proc do
          string :page, :optional, cast: :integer, in: %w[10 20], default: 30
          string :day, :optional, cast: :date, format: :date, default: Date.new(2025, 1, 15)
        end
      )

      expect(contract.request({})).to eq(page: 30, day: Date.new(2025, 1, 15))
    end

    it "can have another type next to transform" do
      contract = build_contract(
        request: proc { string :tags, :optional, transform: ->(value:) { value.split(",") }, default: %w[ruby] }
      )

      expect(contract.request({})).to eq(tags: %w[ruby])
    end

    it "can be a model and a collection, which a response accepts" do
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

    it "can be nil next to in, format and cast" do
      contract = build_contract(
        request: proc do
          string :status, :optional, in: %w[draft], default: nil
          string :email, :optional, format: :email, default: nil
          string :page, :optional, cast: :integer, default: nil
        end
      )

      expect(contract.request({})).to eq(status: nil, email: nil, page: nil)
    end
  end

  it "does not check what a lambda is going to return" do
    contract = build_contract(request: proc { string :status, :optional, in: %w[draft], default: -> { 1 } })

    expect(contract.request({})).to eq(status: 1)
  end
end
