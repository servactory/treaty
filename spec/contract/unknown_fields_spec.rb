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

  it "reach lambdas if their names have letters outside of ASCII" do
    name = "caf\u00E9"
    contract = build_contract(request: proc { string :all, :optional, computed: ->(**fields) { fields.keys.inspect } })

    expect(contract.request({ name => 1 })).to eq(all: [name.to_sym].inspect)
  end

  # JSON of a client can have such a key: Rails checks the bytes of values only.
  describe "with broken bytes in the name" do
    %i[request response].each do |side|
      {
        computed: ->(**fields) { fields.keys.inspect },
        if: ->(**fields) { fields.keys == [:title] },
        unless: ->(**fields) { fields.keys != [:title] },
        transform: ->(value:) { value.upcase },
        default: -> { "Bye" }
      }.each do |option, callable|
        it "change nothing for #{option} in a #{side}" do
          contract = build_contract(side => proc { string :title, option => callable })
          sent = { "title" => "Hello" }

          expect(contract.through(side, { "\xFF" => 1, **sent })).to eq(contract.through(side, sent))
        end
      end
    end

    it "change nothing for a lambda of message" do
      message = -> { "Enter a title" }
      contract = build_contract(request: proc { string :title, required: { is: true, message: } })

      expect(contract).to reject_request({ "\xFF" => 1, "title" => "" }).with_message("Enter a title")
    end
  end
end
