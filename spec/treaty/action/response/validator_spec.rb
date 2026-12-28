# frozen_string_literal: true

RSpec.describe Treaty::Action::Response::Validator do
  def raise_execution(text)
    raise_with_status(Treaty::Exceptions::Execution, 500, "TestTreaty, version 1#{text}")
  end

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
      it "is rejected in place of an object, #{value.class}" do
        expect(contract).to reject_response({ post: value, tags: [] })
          .with_message(a_string_ending_with("Attribute 'post' must be a Hash (object), got #{value.class}"))
      end
    end

    { "a hash" => { title: "Hello" }, "a string" => "Hello", "an array" => ["Hello"] }.each do |title, value|
      it "is rejected in place of an object if #{title} is inside of a delegator" do
        contract = build_contract(response: proc { object(:post) { integer :size } })

        expect(contract).to reject_response({ post: SimpleDelegator.new(value) })
          .with_message(a_string_ending_with("Attribute 'post' must be a Hash (object), got SimpleDelegator"))
      end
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

  describe "a field that the object does not have" do
    { "optional" => [:optional, {}], "with a default" => [nil, { default: "None" }] }.each do |title, (helper, options)|
      it "is Execution if the attribute is #{title}" do
        contract = build_contract(response: proc { object(:post) { string :title, *helper, **options } })

        expect { contract.respond({ post: build_account }) }
          .to raise_execution(": Attribute 'post.title' cannot be read, Account has no field 'title'")
      end
    end

    it "is Execution in an element of an array" do
      contract = build_contract(response: proc { array(:posts) { string :title } })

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

  describe "an object whose respond_to_missing? fails for every name" do
    let(:account) { build_account { def respond_to_missing?(*) = raise("No connection") } }

    {
      "in the root" => [proc { string :title }, ->(account) { account }],
      "in an object" => [proc { object(:post) { string :title } }, ->(account) { { post: account } }],
      "in place of an array" => [proc { array(:posts) { string :title } }, ->(account) { { posts: account } }],
      "in an element" => [proc { array(:posts) { string :title } }, ->(account) { { posts: [account] } }],
      "in an element without a name" =>
        [proc { array(:posts) { object(:_self) { string :title } } }, ->(account) { { posts: [account] } }],
      "in a delegator" =>
        [proc { object(:post) { string :title } }, ->(account) { { post: SimpleDelegator.new(account) } }]
    }.each do |title, (response, wrap)|
      it "is Execution with the original error in cause, #{title}" do
        expect { build_contract(response:).respond(wrap.call(account)) }
          .to raise_execution(": Service raised RuntimeError (No connection)")
          .caused_by(RuntimeError, "No connection").raised_in(__FILE__)
      end
    end

    it "is Execution with the original error in cause, from a service that is a class" do
      result = account
      service = ExecutorCatalog.build(:class) { result }

      expect { define_treaty_with_executor(service, response: proc { string :title }).call!(version: "1", params: {}) }
        .to raise_execution(": Service raised RuntimeError (No connection)")
        .caused_by(RuntimeError, "No connection").raised_in(__FILE__)
    end

    it "is Execution if it fails only when it is asked whether it is a collection" do
      account = build_account { def respond_to_missing?(name, _all) = name == :to_ary ? raise("No connection") : super }

      expect { build_contract(response: proc { string :title }).respond(account) }
        .to raise_execution(": Service raised RuntimeError (No connection)")
        .caused_by(RuntimeError, "No connection").raised_in(__FILE__)
    end
  end

  describe "lambdas and an object in the root" do
    let(:account) do
      Struct.new(:title, :views, :label, :admin).new("Hello", 7, "Sent", true)
    end

    it "pass a declared field under its name" do
      contract = build_contract(
        response: proc do
          string :title
          integer :views, if: ->(title:) { title == "Hello" }
          string :label, computed: ->(views:) { "Views: #{views}" }
        end
      )

      expect(contract.respond(account)).to eq(title: "Hello", views: 7, label: "Views: 7")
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
    let(:account) do
      Class.new do
        def title = "Hello"

        def published? = true
      end.new
    end

    it "pass the object itself to a condition" do
      contract = build_contract(
        response: proc { object(:post) { string :title, if: ->(post:) { post.published? } } }
      )

      expect(contract.respond({ post: account })).to eq(post: { title: "Hello" })
    end

    it "pass the object itself to computed" do
      contract = build_contract(
        response: proc { object(:post) { boolean :published, computed: ->(post:) { post.published? } } }
      )

      expect(contract.respond({ post: account })).to eq(post: { published: true })
    end

    it "pass an element of an array to a condition" do
      contract = build_contract(
        response: proc { array(:posts) { string :title, unless: ->(posts:) { posts.published? } } }
      )

      expect(contract.respond({ posts: [account] })).to eq(posts: [{}])
    end

    it "decide for every place anew, also if one object stands in two" do
      author = Struct.new(:name).new("Ann")
      contract = build_contract(
        response: proc do
          array(:posts) do
            object(:author) { string :name, if: ->(posts:) { posts[:signed] } }
          end
        end
      )

      expect(contract.respond({ posts: [{ signed: true, author: }, { signed: false, author: }] }))
        .to eq(posts: [{ author: { name: "Ann" } }, { author: {} }])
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

    it "is read once in place of an array of values in a group", :aggregate_failures do
      collection.elements << "ruby"
      contract = build_contract(
        response: proc { object(:_self, :optional) { array(:tags, :required) { string :_self } } }
      )

      expect(contract.respond(Struct.new(:tags).new(collection))).to eq(tags: ["ruby"])
      expect(collection.calls).to eq(1)
    end

    it "is rejected if it is empty and the attribute is required" do
      contract = build_contract(response: proc { array(:posts, :required) { string :title } })

      expect { contract.respond({ posts: collection }) }
        .to raise_execution(", response: Attribute 'posts' is required but was not provided or is empty")
    end

    it "is rejected in place of an object" do
      contract = build_contract(response: proc { object(:post) { string :title } })

      expect { contract.respond({ post: collection }) }
        .to raise_execution(", response: Attribute 'post' must be a Hash (object), got Account")
    end

    it "is rejected in the root" do
      expect { build_contract(response: proc { string :title }).respond(collection) }
        .to raise_execution(": Service must return a Hash or an object with fields, got Account")
    end

    it "is Execution if it fails" do
      failing = build_account { def to_ary = raise("No connection") }

      expect { optional.respond({ posts: failing }) }
        .to raise_execution(": Service raised RuntimeError (No connection)")
        .caused_by(RuntimeError, "No connection").raised_in(__FILE__)
    end

    it "is not an object whose to_ary returns nil" do
      account = build_account { def to_ary = nil }

      expect { optional.respond({ posts: account }) }
        .to raise_execution(", response: Attribute 'posts' must be an Array, got Account")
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

    it "is read in the root" do
      expect(build_contract(response: proc { string :title }).respond(parameters)).to eq(title: "Hello")
    end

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
    %i[class lambda].each do |kind|
      describe "that is #{ExecutorCatalog.fetch(kind).title}" do
        def answer(result, kind, response: proc { string :id })
          service = ExecutorCatalog.build(kind) { result }

          define_treaty_with_executor(service, response:).call!(version: "1", params: {}).data
        end

        it "is the hash itself, even if it has the key data" do
          expect(answer({ data: "of the hash" }, kind, response: proc { string :data })).to eq(data: "of the hash")
        end

        it "is data of the result of a Servactory service" do
          report = Class.new(ApplicationService::Base) do
            output :data, type: Hash
            define_method(:call) { outputs.data = { id: "of the data" } }
          end

          expect(answer(report.call!, kind)).to eq(id: "of the data")
        end

        it "is data of an object that has it" do
          report_class = Class.new do
            def id = "of the report"
            def data = { id: "of the data" }
          end

          expect(answer(report_class.new, kind)).to eq(id: "of the data")
        end

        it "is data of a struct that has it" do
          report = Struct.new(:id, :data).new("of the report", { id: "of the data" })

          expect(answer(report, kind)).to eq(id: "of the data")
        end

        it "is data of the result of another contract" do
          other = build_contract(response: proc { string :id }, name: "OtherTreaty")

          expect(answer(other.call(returns: { id: "of the other" }), kind)).to eq(id: "of the other")
        end

        it "is data inside of a delegator that is not around a model" do
          report = SimpleDelegator.new(Struct.new(:data).new({ id: "of the data" }))

          expect(answer(report, kind)).to eq(id: "of the data")
        end

        it "is the object itself if its data is private" do
          report_class = Class.new do
            def id = "of the report"

            private

            def data = raise("Not expected")
          end

          expect(answer(report_class.new, kind)).to eq(id: "of the report")
        end

        it "names the type of data that is not an answer" do
          expect { answer(Struct.new(:data).new("text"), kind) }
            .to raise_execution(": Service must return a Hash or an object with fields, got String")
        end

        it "names the type of data even if the class itself can be called" do
          list_class = Class.new(Array) do
            def self.call(*) = raise("Not expected")
            def self.to_s = "PostList"
          end

          expect { answer(Struct.new(:data).new(list_class.new), kind) }
            .to raise_execution(": Service must return a Hash or an object with fields, got PostList")
        end

        it "is Execution without a cause if data fails with an exception that has a status" do
          report_class = Class.new { def data = raise(ActiveRecord::RecordNotFound, "Couldn't find Report") }

          expect { answer(report_class.new, kind) }.to raise_execution(
            ": Service raised ActiveRecord::RecordNotFound (Couldn't find Report)"
          ).without_cause.raised_in(__FILE__)
        end

        it "is Execution if the object fails when it is asked about data" do
          report_class = Class.new { def respond_to_missing?(*) = raise("No connection") }

          expect { answer(report_class.new, kind) }
            .to raise_execution(": Service raised RuntimeError (No connection)")
            .caused_by(RuntimeError, "No connection").raised_in(__FILE__)
        end

        it "is not read if the response has no attributes" do
          report_class = Class.new { def data = raise("Not expected") }

          expect(answer(report_class.new, kind, response: proc {})).to eq({})
        end

        describe "and returns a model" do
          include_context "with records"

          {
            "a column" => proc { attribute :data, :string, default: "of the model" },
            "an association" => proc { belongs_to :data, class_name: "RecordCatalog::Author", foreign_key: :author_id },
            "a method" => proc { def data = raise("Not expected") }
          }.each do |title, body|
            it "is the model itself if data is #{title}", :aggregate_failures do
              model = stub_const("Report", Class.new(RecordCatalog::Post, &body))
              report = model.new(title: "Hello", author: RecordCatalog::Author.new(name: "Ann"))

              [report, SimpleDelegator.new(report)].each do |result|
                expect(answer(result, kind, response: proc { string :title })).to eq(title: "Hello")
              end
            end
          end

          it "has data among its fields" do
            model = stub_const("Report", Class.new(RecordCatalog::Post) { attribute :data, :string, default: "Text" })

            expect(answer(model.new, kind, response: proc { string :data })).to eq(data: "Text")
          end
        end

        it "is the model itself if it is not a record" do
          model = Class.new do
            include ActiveModel::Model
            include ActiveModel::Attributes

            attribute :id, :string
            attribute :data, :string
          end

          expect(answer(model.new(id: "of the model", data: "Text"), kind)).to eq(id: "of the model")
        end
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
