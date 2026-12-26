# frozen_string_literal: true

RSpec.describe "The type option" do # rubocop:disable RSpec/DescribeClass
  describe "the type of a declaration" do
    it_behaves_like "an option on every level", :integer, {}, passes: { 1 => 1 }, rejects: ["1"]
    it_behaves_like "an option on every level", :object, {},
                    passes: { { title: "Hello" } => { title: "Hello" } }, rejects: ["Hello"]
    it_behaves_like "an option on every level", :array, {}, passes: { ["ruby"] => ["ruby"] }, rejects: ["ruby"]
    it_behaves_like "an option on every level", :integer, {}, passes: { 1 => 1 }, rejects: ["1"], entity: true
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
          .to reject_response({ post: account }).with_message(a_string_including("'post'", "Account"))
      end
    end
  end
end
