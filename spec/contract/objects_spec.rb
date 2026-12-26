# frozen_string_literal: true

RSpec.describe "Objects in place of hashes" do # rubocop:disable RSpec/DescribeClass
  describe "HashWithIndifferentAccess from a service" do
    it "is read in the root" do
      contract = build_contract(response: proc { string :title })

      expect(contract.respond({ title: "Hello", admin: true }.with_indifferent_access)).to eq(title: "Hello")
    end

    it "is read in an object" do
      contract = build_contract(response: proc { object(:post) { string :title } })

      expect(contract.respond({ post: { title: "Hello", admin: true }.with_indifferent_access }))
        .to eq(post: { title: "Hello" })
    end

    it "is read in an array" do
      contract = build_contract(response: proc { array(:posts) { string :title } })

      expect(contract.respond({ posts: [{ title: "Hello", admin: true }.with_indifferent_access] }))
        .to eq(posts: [{ title: "Hello" }])
    end
  end

  describe "a hash with a symbol and a string for one name" do
    it "gives the value of the symbol whichever comes first", :aggregate_failures do
      contract = build_contract(response: proc { string :id })

      expect(contract.respond({ :id => "symbol", "id" => "string" })).to eq(id: "symbol")
      expect(contract.respond({ "id" => "string", :id => "symbol" })).to eq(id: "symbol")
    end
  end

  describe "a value of a service that has no fields" do
    let(:contract) do
      build_contract(
        response: proc do
          object(:post) { string :title, :optional }
          array(:tags) { string :title, :optional }
        end
      )
    end

    it "is rejected if a hash stands in place of an array" do
      expect(contract).to reject_response({ post: { title: "Hello" }, tags: {} }).naming(:tags)
    end

    it "is rejected if an array stands in place of an object" do
      expect(contract).to reject_response({ post: [{ title: "Hello" }], tags: [] }).naming(:post)
    end

    [
      true, false, "Hello", :hello, 1, 1.5, 3r, BigDecimal("1.5"),
      Date.new(2025, 1, 15), Time.utc(2025, 1, 15), DateTime.new(2025, 1, 15), String, Kernel, proc {}
    ].each do |value|
      it "is rejected in place of an object, #{value.class} #{value.inspect[0, 20]}" do
        expect(contract).to reject_response({ post: value, tags: [] })
      end
    end
  end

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

  describe "a hash with string keys" do
    it "is read on every level" do
      declaration = proc do
        string :title
        object(:author) { string :name }
        array(:tags) { string :label }
      end
      data = {
        "title" => "Hello",
        "author" => { "name" => "Ann", "admin" => true },
        "tags" => [{ "label" => "ruby", "admin" => true }],
        "admin" => true
      }
      contract = build_contract(request: declaration, response: declaration)

      result = contract.call(params: data, returns: data)

      expect([contract.calls.last, result.data])
        .to all(eq(title: "Hello", author: { name: "Ann" }, tags: [{ label: "ruby" }]))
    end
  end

  describe "a result of a service that is not a hash" do
    [nil, [{ title: "Hello" }], "Hello", 1, true, Date.new(2025, 1, 15), String].each do |result|
      it "is Execution for #{result.inspect}" do
        contract = build_contract(response: proc { string :title })

        expect(contract).to reject_response(result).with_message(
          "TestTreaty, version 1: Service must return a Hash or an object with fields, got #{result.class}"
        )
      end
    end
  end

  describe "nil in place of params" do
    it "is the same as an empty hash" do
      contract = build_contract(request: proc { integer :page, default: 1 })

      expect(contract.request(nil)).to eq(page: 1)
    end
  end
end
