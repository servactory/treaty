# frozen_string_literal: true

RSpec.describe Treaty::Action::Response::Validator do
  def raise_execution(text)
    raise_with_status(Treaty::Exceptions::Execution, 500, "TestTreaty, version 1#{text}")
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
      1, "Hello", Date.new(2025, 1, 15), String, SimpleDelegator.new("Hello"), SimpleDelegator.new({ title: "Hello" })
    ].each do |value|
      it "is rejected in place of an object, #{value.class} #{value}" do
        expect(contract).to reject_response({ post: value, tags: [] })
          .with_message(a_string_ending_with("Attribute 'post' must be a Hash (object), got #{value.class}"))
      end
    end
  end

  describe "a result of a service that is not a hash" do
    [nil, [{ title: "Hello" }], "Hello"].each do |result|
      it "is Execution for #{result.inspect}" do
        contract = build_contract(response: proc { string :title })

        expect(contract).to reject_response(result).with_message(
          "TestTreaty, version 1: Service must return a Hash or an object with fields, got #{result.class}"
        )
      end
    end
  end

  describe "a field that the object does not have" do
    it "is Execution, even if the attribute is optional" do
      contract = build_contract(response: proc { array(:posts) { string :title, :optional } })

      expect { contract.respond({ posts: [{ title: "Hello" }, build_account] }) }
        .to raise_execution(": Attribute 'posts[1].title' cannot be read, Account has no field 'title'")
    end

    it "is Execution in the root" do
      expect { build_contract(response: proc { string :title }).respond(build_account) }
        .to raise_execution(": Attribute 'title' cannot be read, Account has no field 'title'")
    end

    describe "together with its whole group" do
      let(:contract) do
        build_contract(
          response: proc do
            string :title
            object(:_self, :optional) do
              string :city, :required
              string :country, default: "NO"
              string :label, computed: ->(title:) { "Post #{title}" }
            end
          end
        )
      end

      it "is not sent if the group is optional" do
        expect(contract.respond(Struct.new(:title).new("Hello")))
          .to eq(title: "Hello", city: nil, country: "NO", label: "Post Hello")
      end

      it "is Execution if the object has another field of the group" do
        account = build_account(Struct.new(:title, :country))

        expect { contract.respond(account) }
          .to raise_execution(": Attribute 'city' cannot be read, Account has no field 'city'")
      end
    end
  end

  describe "an object whose respond_to_missing? fails" do
    let(:account) { build_account { def respond_to_missing?(*) = raise("No connection") } }

    {
      "in place of an object" => proc { object(:post) { string :title } },
      "in place of an array" => proc { array(:post) { string :title } }
    }.each do |title, response|
      it "is Execution with the original error in cause, #{title}" do
        expect { build_contract(response:).respond({ post: account }) }
          .to raise_execution(": Service raised RuntimeError (No connection)")
          .caused_by(RuntimeError, "No connection").raised_in(__FILE__)
      end
    end
  end

  describe "lambdas and an object in the root" do
    let(:account) do
      Struct.new(:title, :views, :label, :admin).new("Hello", 7, "Sent", true)
    end

    it "pass all declared fields, also a computed one and one whose condition is not met" do
      contract = build_contract(
        response: proc do
          string :title
          integer :views, if: -> { false }
          string :label, computed: ->(**attributes) { attributes.inspect }
        end
      )

      expect(contract.respond(account))
        .to eq(title: "Hello", label: { title: "Hello", views: 7, label: "Sent" }.inspect)
    end

    it "do not see a field that is not declared" do
      contract = build_contract(response: proc { string :title, if: ->(admin:) { admin } })

      expect { contract.respond(account) }
        .to raise_execution(
          ", response: Conditional evaluation failed for attribute 'title'. ArgumentError (missing keyword: :admin)"
        ).caused_by(ArgumentError, "missing keyword: :admin").raised_in(__FILE__)
    end

    it "get nil for a declared field that the object does not have, and no key among all fields" do
      contract = build_contract(
        response: proc do
          string :title
          string :nope, if: ->(nope:) { nope }
          string :named, computed: ->(named:) { named.inspect }
          string :all, computed: ->(**attributes) { attributes.keys.join(", ") }
        end
      )

      expect(contract.respond(account)).to eq(title: "Hello", named: "nil", all: "title")
    end
  end

  describe "lambdas and an object inside of a hash" do
    it "pass the object itself to a condition" do
      account = build_account do
        def title = "Hello"

        def published? = true
      end
      contract = build_contract(
        response: proc { object(:post) { string :title, if: ->(post:) { post.published? } } }
      )

      expect(contract.respond({ post: account })).to eq(post: { title: "Hello" })
    end
  end

  describe "a collection of the application" do
    let(:collection) do
      build_account do
        attr_reader :calls

        def elements = @elements ||= []

        def to_ary
          @calls = calls.to_i + 1
          elements.dup
        end
      end
    end

    let(:optional) { build_contract(response: proc { array(:posts) { string :title } }) }

    it "is read once in place of an array", :aggregate_failures do
      collection.elements << { title: "Hello" } << Struct.new(:title).new("Bye")

      expect(optional.respond({ posts: collection })).to eq(posts: [{ title: "Hello" }, { title: "Bye" }])
      expect(collection.calls).to eq(1)
    end

    it "is rejected in the root" do
      expect { build_contract(response: proc { string :title }).respond(collection) }
        .to raise_execution(": Service must return a Hash or an object with fields, got Account")
    end

    it "is not a Set" do
      expect { optional.respond({ posts: Set[{ title: "Hello" }] }) }
        .to raise_execution(", response: Attribute 'posts' must be an Array, got Set")
    end
  end

  describe "an object with fields whose empty? returns true" do
    it "fills a required attribute, and empty? is not called" do
      account = build_account(Struct.new(:title)) { def empty? = raise("Not to be called") }
      account.title = "Hello"
      contract = build_contract(response: proc { object(:post, :required) { string :title } })

      expect(contract.respond({ post: account })).to eq(post: { title: "Hello" })
    end
  end

  describe "ActionController::Parameters from a service" do
    let(:parameters) { ActionController::Parameters.new(title: "Hello", admin: true) }

    it "is read in an object and in an array" do
      contract = build_contract(
        response: proc do
          object(:post) { string :title }
          array(:posts) { string :title }
        end
      )

      expect(contract.respond({ post: parameters, posts: [parameters] }))
        .to eq(post: { title: "Hello" }, posts: [{ title: "Hello" }])
    end
  end

  describe "the result of a service" do
    def answer(result, response: proc { string :id })
      define_treaty_with_executor(->(**) { result }, response:).call!(version: "1", params: {}).data
    end

    it "is the hash itself, even if it has the key data" do
      expect(answer({ data: "of the hash" }, response: proc { string :data })).to eq(data: "of the hash")
    end

    it "is data of an object that has it" do
      report = Struct.new(:id, :data).new("of the report", { id: "of the data" })

      expect(answer(report)).to eq(id: "of the data")
    end

    it "is data of the result of another contract" do
      other = build_contract(response: proc { string :id }, name: "OtherTreaty")

      expect(answer(other.call(returns: { id: "of the other" }))).to eq(id: "of the other")
    end

    it "is Execution without a cause if data fails with an exception that has a status" do
      report_class = Class.new { def data = raise(ActiveRecord::RecordNotFound, "Couldn't find Report") }

      expect { answer(report_class.new) }.to raise_execution(
        ": Service raised ActiveRecord::RecordNotFound (Couldn't find Report)"
      ).without_cause.raised_in(__FILE__)
    end

    describe "that is a model" do
      include_context "with records"

      it "is the model itself, even if it has the column data", :aggregate_failures do
        model = stub_const("Report", Class.new(RecordCatalog::Post) { attribute :data, :string, default: "Text" })
        report = model.new(title: "Hello")

        [report, SimpleDelegator.new(report)].each do |result|
          expect(answer(result, response: proc { string :title })).to eq(title: "Hello")
        end
      end

      it "is the model itself if it is not a record" do
        model = Class.new do
          include ActiveModel::Model
          include ActiveModel::Attributes

          attribute :id, :string
          attribute :data, :string
        end

        expect(answer(model.new(id: "of the model", data: "Text"))).to eq(id: "of the model")
      end
    end

    describe "that is a Servactory service" do
      def answer(response, &body)
        service = Class.new(ApplicationService::Base, &body)

        define_treaty_with_executor(service, response:).call!(version: "1", params: {}).data
      end

      it "is data of its result" do
        result = answer(proc { string :id }) do
          output :data, type: Hash
          output :id, type: String
          define_method(:call) do
            outputs.data = { id: "of the data" }
            outputs.id = "of the result"
          end
        end

        expect(result).to eq(id: "of the data")
      end

      it "is its result if there is no output with the name data" do
        result = answer(proc { object(:post) { string :title } }) do
          output :post, type: Hash
          define_method(:call) { outputs.post = { title: "Hello", admin: true } }
        end

        expect(result).to eq(post: { title: "Hello" })
      end
    end
  end
end
