# frozen_string_literal: true

RSpec.describe "The default option" do # rubocop:disable RSpec/DescribeClass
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

  describe "with a hash that has other keys next to the value" do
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
end
