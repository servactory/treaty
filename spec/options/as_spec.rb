# frozen_string_literal: true

RSpec.describe "The as option" do # rubocop:disable RSpec/DescribeClass
  { "as: :title" => :title, "as: { is: :title }" => { is: :title } }.each do |form, as|
    describe "#{form}, which renames `field` to `title`," do
      it_behaves_like "an option on every level", :string, { as:, required: false },
                      passes: { "Hello" => "Hello", nil => nil }, as: :title, levels: LevelCatalog.names - [:self]
      it_behaves_like "an option on every level", :string, { as:, required: false },
                      passes: { "Hello" => "Hello", nil => nil }, as: :title, levels: LevelCatalog.names - [:self],
                      entity: true
    end
  end

  describe "of two attributes that swap their names" do
    let(:sent) { { post: { title: "Hello", summary: "Text" }, posts: [{ title: "First", summary: "Second" }] } }
    let(:received) { { post: { summary: "Hello", title: "Text" }, posts: [{ summary: "First", title: "Second" }] } }
    let(:declaration) do
      swapped = proc do
        string :title, as: :summary
        string :summary, as: :title
      end

      proc do
        object(:post, &swapped)
        array(:posts, &swapped)
      end
    end

    it "keeps the values apart in a request" do
      expect(build_contract(request: declaration).request(sent)).to eq(received)
    end

    it "keeps the values apart in a response" do
      expect(build_contract(response: declaration).respond(sent)).to eq(received)
    end
  end

  describe "of an attribute with a wrong value" do
    it "leaves the name the client sent in the message" do
      contract = build_contract(request: proc { string :handle, as: :value })

      expect(contract).to reject_request({ handle: 1 }).naming(:handle)
    end
  end

  %i[request response].each do |side|
    it "renames an object and an array with blocks in a #{side}" do
      contract = build_contract(
        side => proc do
          object(:post, as: :article) { string :title }
          array(:tags, as: :labels) { string :_self }
        end
      )

      expect(contract.through(side, { post: { title: "Hello" }, tags: ["ruby"] }))
        .to eq(article: { title: "Hello" }, labels: ["ruby"])
    end
  end
end
