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
end
