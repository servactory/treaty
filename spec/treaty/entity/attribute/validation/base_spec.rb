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

    it "reach lambdas if their names have letters outside of ASCII" do
      name = "caf\u00E9"
      contract = build_contract(
        request: proc { string :all, :optional, computed: ->(**fields) { fields.keys.inspect } }
      )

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

    describe "in a response without a block" do
      {
        "nil" => nil,
        "a hash" => { title: "Hello" },
        "an array" => [{ title: "Hello" }],
        "a string" => "Hello",
        "a number" => 1,
        "an object whose method fails" => Class.new { def title = raise("Not to be read") }.new
      }.each do |title, returned|
        it "is an empty hash if the service returned #{title}" do
          treaty = define_treaty do
            version 1 do
              request { string :title }
              response 204
              delegate_to ->(**) { returned }
            end
          end

          result = treaty.call!(version: "1", params: { title: "Hello" })

          expect([result.data, result.status]).to eq([{}, 204])
        end
      end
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
      "a condition in an object and the attribute it reads in the next object" => [
        proc do
          object(:a) { string :title, :optional, if: ->(b:) { b[:n].positive? } }
          object(:b) { integer :n }
        end,
        { a: { title: "Hello" }, b: { n: "1" } },
        "Attribute 'b.n' must be an Integer, got String"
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

    it "puts an attribute that cast cannot convert before the condition that reads it" do
      contract = build_contract(
        request: proc do
          string :title, :optional, if: ->(page:) { Integer(page).positive? }
          string :page, cast: :integer
        end
      )

      expect(contract).to reject_request({ title: "Hello", page: "abc" })
        .with_message("Cast failed for attribute 'page' from 'string' to 'integer'")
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
    describe "the class of the value" do
      let(:contract) { build_contract(request: proc { string :title }) }

      { true => "TrueClass", false => "FalseClass" }.each do |value, class_name|
        it "is #{class_name} for #{value}" do
          expect(contract).to reject_request({ title: value })
            .with_message("Attribute 'title' must be a String, got #{class_name}")
        end
      end
    end

    describe "the first wrong attribute in the order of declaration" do
      let(:contract) do
        build_contract(
          request: proc do
            string :title, :required
            integer :views
            string :status, in: %w[draft published]
            string :email, format: :email
          end
        )
      end

      {
        title: {},
        views: { title: "Hello" },
        status: { title: "Hello", views: 1 },
        email: { title: "Hello", views: 1, status: "draft" }
      }.each do |blamed, valid|
        it "is #{blamed} after #{valid.size} valid ones" do
          wrong = { email: "ann", status: "archived", views: "1", title: "" }

          expect(contract).to reject_request(wrong.merge(valid)).naming(blamed)
        end
      end

      it "is an attribute of a group that is declared before the others" do
        contract = build_contract(
          request: proc do
            object(:_self) { integer :page }
            string :title
          end
        )

        expect(contract).to reject_request({ page: "1", title: 1 }).naming(:page)
      end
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
    # Every method is one that Treaty calls by itself: no attribute of the contract names it.
    failing = {
      "nil? of an object" => [Object, :nil?, proc { string :field }],
      "== of an object" => [Object, :==, proc { string :field, cast: :integer }],
      "empty? of a string" => [String, :empty?, proc { string :field, :required }],
      "class of an object" => [Object, :class, proc { string :field }],
      "respond_to? of an object" => [Object, :respond_to?, proc { object(:field) { string :id } }]
    }

    def build_value(parent, method, error)
      Class.new(parent) { define_method(method) { |*| raise error } }.new
    end

    def raise_breakdown(error)
      text = "TestTreaty, version 1: Checking the data raised #{error}"

      raise_with_status(Treaty::Exceptions::Execution, 500, text)
    end

    failing.except("respond_to? of an object").each do |title, (parent, method, response)|
      describe "in a response, #{title}" do
        let(:contract) { build_contract(response:) }

        it "is a breakdown without a cause if the exception has a status" do
          error = ActiveRecord::RecordNotFound.new("No country")

          expect { contract.respond({ field: build_value(parent, method, error) }) }
            .to raise_breakdown("ActiveRecord::RecordNotFound (No country)").without_cause.raised_in(__FILE__)
        end

        it "is a breakdown if the exception is a refusal" do
          error = Treaty::Exceptions::Failure.new("Already paid")

          expect { contract.respond({ field: build_value(parent, method, error) }) }
            .to raise_breakdown("Treaty::Exceptions::Failure (Already paid)").without_cause.raised_in(__FILE__)
        end

        it "is a breakdown if the exception has no status" do
          expect { contract.respond({ field: build_value(parent, method, RuntimeError.new("No country")) }) }
            .to raise_breakdown("RuntimeError (No country)").caused_by(RuntimeError, "No country").raised_in(__FILE__)
        end
      end
    end

    sources = %i[computed default].product(failing.except("empty? of a string").to_a)
    sources.each do |option, (title, (parent, method, block))|
      describe "from #{option} in a request, #{title}" do
        def request_with(option, value, block)
          contract = build_contract(
            request: proc { object(:post, :optional, option => -> { { field: value } }, &block) }
          )

          contract.request({})
        end

        it "is a refusal if the exception has a status" do
          value = build_value(parent, method, ActiveRecord::RecordNotFound.new("No country"))

          expect { request_with(option, value, block) }
            .to raise_with_status(Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found")
            .caused_by(ActiveRecord::RecordNotFound, "No country")
        end

        it "is a breakdown if the exception has no status" do
          value = build_value(parent, method, RuntimeError.new("No country"))

          expect { request_with(option, value, block) }
            .to raise_breakdown("RuntimeError (No country)").caused_by(RuntimeError, "No country").raised_in(__FILE__)
        end
      end
    end

    it "keeps the backtrace of the exception and names it in the log if it rejects a request", :aggregate_failures do
      allow(Rails.logger).to receive(:info)
      error = ActiveRecord::RecordNotFound.new("No country")
      value = build_value(Object, :==, error)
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

    describe "next to the errors of Treaty itself" do
      before { allow(Rails.logger).to receive(:info) }

      it "leaves a rejected request as it is", :aggregate_failures do
        contract = build_contract(request: proc { string :title })

        expect { contract.request({ title: "" }) }.to raise_with_status(
          Treaty::Exceptions::Validation, 422, "Attribute 'title' is required but was not provided or is empty"
        ).without_cause
        expect(Rails.logger).not_to have_received(:info)
      end

      it "leaves a wrong response as it is" do
        contract = build_contract(response: proc { string :id })

        expect { contract.respond({ id: 1 }) }.to raise_with_status(
          Treaty::Exceptions::Execution,
          500,
          "TestTreaty, version 1, response: Attribute 'id' must be a String, got Integer"
        ).without_cause
      end
    end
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
end
