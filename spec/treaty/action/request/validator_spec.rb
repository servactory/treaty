# frozen_string_literal: true

RSpec.describe Treaty::Action::Request::Validator do
  describe "an object with fields in a request" do
    let(:post) { Struct.new(:title).new("Hello") }

    it "is rejected in place of a hash" do
      contract = build_contract(request: proc { object(:post) { string :title } })

      expect(contract).to reject_request({ post: }).naming(:post)
    end

    it "is rejected in place of a hash in an array" do
      contract = build_contract(request: proc { array(:posts) { string :title } })

      expect(contract).to reject_request({ posts: [post] })
    end
  end

  describe "nil in place of params" do
    it "is the same as an empty hash" do
      contract = build_contract(request: proc { integer :page, default: 1 })

      expect(contract.request(nil)).to eq(page: 1)
    end
  end
end
