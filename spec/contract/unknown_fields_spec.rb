# frozen_string_literal: true

RSpec.describe "Undeclared fields" do # rubocop:disable RSpec/DescribeClass
  describe "in a request" do
    it "do not reach the service from the root" do
      contract = build_contract(request: proc { string :title })

      expect(contract.request({ title: "Hello", admin: true })).to eq(title: "Hello")
    end

    it "do not reach the service from an object" do
      contract = build_contract(request: proc { object(:post) { string :title } })

      expect(contract.request({ post: { title: "Hello", admin: true } })).to eq(post: { title: "Hello" })
    end

    it "do not reach the service from an object in an array" do
      contract = build_contract(request: proc { array(:posts) { string :title } })

      expect(contract.request({ posts: [{ title: "First", admin: true }, { title: "Second", role: "admin" }] }))
        .to eq(posts: [{ title: "First" }, { title: "Second" }])
    end
  end

  describe "in a response" do
    it "do not reach the client from the root" do
      contract = build_contract(response: proc { string :title })

      expect(contract.respond({ title: "Hello", password: "secret" })).to eq(title: "Hello")
    end
  end
end
