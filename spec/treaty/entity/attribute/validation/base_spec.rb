# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Validation::Base do
  describe "undeclared fields" do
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

    # JSON of a client can have such a key: Rails checks the bytes of values only.
    it "change nothing for a lambda if their names have broken bytes" do
      contract = build_contract(
        request: proc { string :names, computed: ->(**fields) { fields.keys.inspect } }
      )

      expect(contract.request({ "\xFF" => 1, "title" => "Hello" })).to eq(names: "[:title]")
    end
  end

  describe "a side without attributes" do
    let(:contract) { build_contract(request: proc {}, response: proc {}) }

    it "passes nothing to the service" do
      expect(contract.request({ admin: true })).to eq({})
    end

    it "returns nothing to the client, whatever the service returned", :aggregate_failures do
      expect(contract.respond({ password: "secret" })).to eq({})
      expect(contract.respond(nil)).to eq({})
    end

    it "passes empty params to the service if there is no request" do
      treaty = define_treaty do
        version 1 do
          response(200) { object(:received, type: Hash) }
          delegate_to ->(params:) { { received: { params: } } }
        end
      end

      expect(treaty.call!(version: "1", params: { admin: true }).data).to eq(received: { params: {} })
    end
  end

  describe "the order of checks" do
    # The lambdas fail on a wrong value, so a message about the value shows that it was checked before they ran.
    {
      "a condition in an object and the attribute it reads, declared later in the root" => [
        proc do
          object(:post) { string :title, :optional, if: ->(kind:) { kind.start_with?("a") } }
          string :kind
        end,
        { post: { title: "Hello" }, kind: 1 },
        "Attribute 'kind' must be a String, got Integer"
      ],
      "computed in an object and the attribute it reads, declared later in the root" => [
        proc do
          object :cart do
            integer :price
            integer :total, :optional, computed: ->(cart:, rate:) { cart[:price] * rate }
          end
          integer :rate
        end,
        { cart: { price: 2 }, rate: "3" },
        "Attribute 'rate' must be an Integer, got String"
      ],
      "computed in an element and the next element" => [
        proc do
          array :items do
            integer :price
            integer :total, :optional, computed: ->(items:) { items.sum { |item| item[:price] } }
          end
        end,
        { items: [{ price: 2 }, { price: "3" }] },
        "Attribute 'items[1].price' must be an Integer, got String"
      ],
      "computed and an attribute whose condition is met" => [
        proc do
          object(:a) { integer :total, :optional, computed: ->(b:) { b[:m] + 1 } }
          object(:b) { integer :m, if: ->(**) { true } }
        end,
        { a: { total: 0 }, b: { m: "1" } },
        "Attribute 'b.m' must be an Integer, got String"
      ],
      "computed and an attribute that cast cannot convert" => [
        proc do
          integer :offset, :optional, computed: ->(page:) { Integer(page) * 10 }
          string :page, cast: :integer
        end,
        { page: "abc" },
        "Cast failed for attribute 'page' from 'string' to 'integer'"
      ],
      "a condition and an attribute in an earlier object whose own condition is met" => [
        proc do
          object(:a, if: ->(**) { true }) { integer :n, if: ->(**) { true } }
          string :title, :optional, if: ->(a:) { a[:n].positive? }
        end,
        { a: { n: "1" }, title: "Hello" },
        "Attribute 'a.n' must be an Integer, got String"
      ]
    }.each do |title, (request, params, message)|
      it "puts the attribute first: #{title}" do
        expect(build_contract(request:)).to reject_request(params).with_message(message)
      end
    end

    it "puts an attribute without a condition first, even if it is declared later" do
      contract = build_contract(
        request: proc do
          integer :views, if: ->(**) { true }
          integer :page
        end
      )

      expect(contract).to reject_request({ views: "1", page: "2" })
        .with_message("Attribute 'page' must be an Integer, got String")
    end
  end

  describe "what an error blames" do
    it "is the first wrong attribute in the order of declaration" do
      contract = build_contract(
        request: proc do
          object(:_self) { integer :page }
          string :title
        end
      )

      expect(contract).to reject_request({ title: 1, page: "1" }).naming(:page)
    end

    describe "the path of the attribute" do
      let(:contract) do
        build_contract(
          request: proc do
            object(:_self) { integer :page, :optional }
            object(:post, :optional) do
              object(:author, :optional) { string :email }
              object(:_self, :optional) { string :slug }
            end
            array(:tags, :optional) { string :_self }
            array(:posts, :optional) { string :title }
            array(:matrix, :optional) { array(:_self) { integer :_self } }
          end
        )
      end

      {
        { page: "1" } => "Attribute 'page' must be an Integer, got String",
        { post: { author: { email: 1 } } } => "Attribute 'post.author.email' must be a String, got Integer",
        { post: { slug: 1 } } => "Attribute 'post.slug' must be a String, got Integer",
        { tags: ["ruby", 1] } => "Attribute 'tags[1]' must be a String, got Integer",
        { posts: [{ title: "Hello" }, { title: 1 }] } => "Attribute 'posts[1].title' must be a String, got Integer",
        { posts: ["Hello"] } => "Attribute 'posts[0]' must be a Hash (object), got String",
        { matrix: [[1], ["2"]] } => "Attribute 'matrix[1][0]' must be an Integer, got String"
      }.each do |params, message|
        it "is in the message: #{message}" do
          expect(contract).to reject_request(params).with_message(message)
        end
      end
    end
  end

  describe "a value whose own method fails" do
    let(:error) { ActiveRecord::RecordNotFound.new("No country") }
    let(:value) do
      error = self.error

      Class.new { define_method(:==) { |_other| raise error } }.new
    end

    it "is a breakdown without a cause in a response if the exception has a status" do
      contract = build_contract(response: proc { string :age, cast: :integer })

      expect { contract.respond({ age: value }) }
        .to raise_breakdown("ActiveRecord::RecordNotFound (No country)").without_cause.raised_in(__FILE__)
    end

    it "keeps the backtrace of the exception and names it in the log if it rejects a request", :aggregate_failures do
      allow(Rails.logger).to receive(:info)
      value = self.value
      contract = build_contract(
        request: proc { object(:post, computed: -> { { age: value } }) { string :age, cast: :integer } }
      )

      expect { contract.request({}) }.to raise_error(Treaty::Exceptions::Rejection) { |rejection|
        expect(rejection.cause).to equal(error)
        expect(error.backtrace.first).to include(__FILE__)
      }
      expect(Rails.logger).to have_received(:info).once.with(
        start_with(
          "TestTreaty, version 1: Checking the data raised " \
          "ActiveRecord::RecordNotFound (No country), "
        )
      )
    end
  end

  it "writes nothing to the log about a value that it rejects", :aggregate_failures do
    allow(Rails.logger).to receive(:info)
    contract = build_contract(request: proc { string :title })

    expect(contract).to reject_request({ title: "" })
    expect(Rails.logger).not_to have_received(:info)
  end

  describe "a hash with a symbol and a string for one name" do
    it "gives the value of the symbol whichever comes first", :aggregate_failures do
      contract = build_contract(response: proc { string :id })

      expect(contract.respond({ :id => "symbol", "id" => "string" })).to eq(id: "symbol")
      expect(contract.respond({ "id" => "string", :id => "symbol" })).to eq(id: "symbol")
    end
  end

  describe "a hash with string keys" do
    it "is read on every level" do
      declaration = proc do
        string :title
        object(:author) { string :name }
        array(:tags) { string :label }
        string :slug, :optional, computed: ->(title:) { title.downcase }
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
        .to all(eq(title: "Hello", author: { name: "Ann" }, tags: [{ label: "ruby" }], slug: "hello"))
    end
  end
end
