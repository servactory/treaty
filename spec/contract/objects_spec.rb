# frozen_string_literal: true

RSpec.describe "Objects in place of hashes" do # rubocop:disable RSpec/DescribeClass
  # A service can return one, so there is no way around the class itself.
  let(:open_struct) { OpenStruct } # rubocop:disable Style/OpenStructUse

  def raise_execution(text)
    raise_with_status(Treaty::Exceptions::Execution, 500, "TestTreaty, version 1#{text}")
  end

  # Defines the class under the name that texts of errors show.
  def build_account(superclass = Object, &block)
    stub_const("Account", Class.new(superclass, &block)).new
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

  describe "an object with fields from a service" do
    active_model = Class.new do
      include ActiveModel::Model
      include ActiveModel::Attributes

      attribute :title, :string
      attribute :admin, :boolean
    end
    plain = Class.new do
      attr_reader :title, :admin

      def initialize(title:, admin:)
        @title = title
        @admin = admin
      end
    end

    shared_examples "a source of fields" do
      let(:object) { model.new(title: "Hello", admin: true) }

      it "is read in the root" do
        expect(build_contract(response: proc { string :title }).respond(object)).to eq(title: "Hello")
      end

      it "is read in an object" do
        contract = build_contract(response: proc { object(:post) { string :title } })

        expect(contract.respond({ post: object })).to eq(post: { title: "Hello" })
      end

      it "is read in an array" do
        contract = build_contract(response: proc { array(:posts) { string :title } })

        expect(contract.respond({ posts: [object] })).to eq(posts: [{ title: "Hello" }])
      end

      it "is Execution without a declared field" do
        account = stub_const("Account", Class.new(model)).new(title: "Hello", admin: true)
        contract = build_contract(response: proc { object(:post) { string :subtitle } })

        expect { contract.respond({ post: account }) }
          .to raise_execution(": Attribute 'post.subtitle' cannot be read, Account has no field 'subtitle'")
          .without_cause
      end
    end

    {
      "Struct" => Struct.new(:title, :admin, keyword_init: true),
      "Data" => Data.define(:title, :admin),
      "a plain object" => plain,
      "a model with ActiveModel::Attributes" => active_model
    }.each do |title, model|
      describe title do
        let(:model) { model }

        it_behaves_like "a source of fields"
      end
    end

    describe "OpenStruct" do
      let(:model) { open_struct }

      it_behaves_like "a source of fields"
    end

    it "is read inside of objects of other classes" do
      author = Data.define(:name, :links).new(name: "Ann", links: [Struct.new(:url).new("https://example.com")])
      contract = build_contract(
        response: proc do
          object(:post) do
            string :title
            object(:author) do
              string :name
              array(:links) { string :url }
            end
          end
        end
      )

      expect(contract.respond({ post: active_model_with(title: "Hello", author:) }))
        .to eq(post: { title: "Hello", author: { name: "Ann", links: [{ url: "https://example.com" }] } })
    end

    it "is read next to hashes in one array" do
      contract = build_contract(response: proc { array(:posts) { string :title } })
      posts = [{ title: "First" }, Struct.new(:title).new("Second"), { "title" => "Third" }]

      expect(contract.respond({ posts: })).to eq(posts: [{ title: "First" }, { title: "Second" }, { title: "Third" }])
    end

    it "goes through as, cast and transform" do
      contract = build_contract(
        response: proc do
          object(:post) do
            string :title, transform: ->(value:) { value.upcase }
            string :views, cast: :integer
            string :slug, as: :path
          end
        end
      )

      expect(contract.respond({ post: Struct.new(:title, :views, :slug).new("Hello", "7", "hello") }))
        .to eq(post: { title: "HELLO", views: 7, path: "hello" })
    end

    def active_model_with(**fields)
      Class.new do
        include ActiveModel::Model

        attr_accessor(*fields.keys)
      end.new(fields)
    end
  end

  describe "what counts as a field of an object" do
    let(:title_contract) { build_contract(response: proc { object(:post) { string :title } }) }

    it "is a method of its class, also if every object has one of that name" do
      object = Class.new do
        def hash = "a1b2"

        def method = "GET"
      end.new
      contract = build_contract(
        response: proc do
          string :hash
          string :method
        end
      )

      expect(contract.respond(object)).to eq(hash: "a1b2", method: "GET")
    end

    it "is a member of a Struct called like a method of Struct" do
      fields = { size: 5, values: [1, 2], class: "wide" }
      contract = build_contract(
        response: proc do
          integer :size
          array(:values) { integer :_self }
          string :class
        end
      )

      expect(contract.respond(Struct.new(*fields.keys).new(*fields.values))).to eq(fields)
    end

    it "is a method of its class called like a method of a record" do
      permissions = Class.new do
        def destroy = "admin"

        def update = "author"
      end
      contract = build_contract(
        response: proc do
          string :destroy
          string :update
        end
      )
      objects = [
        Struct.new(:destroy, :update).new("admin", "author"),
        Data.define(:destroy, :update).new(destroy: "admin", update: "author"),
        open_struct.new(destroy: "admin", update: "author"),
        permissions.new,
        SimpleDelegator.new(permissions.new)
      ]

      expect(objects.map { |object| contract.respond(object) }).to all(eq(destroy: "admin", update: "author"))
    end

    it "is not a private method" do
      account = build_account do
        private

        def title = "Hello"
      end

      expect { title_contract.respond({ post: account }) }
        .to raise_execution(": Attribute 'post.title' cannot be read, Account has no field 'title'")
    end

    it "is not a method of Struct" do
      account = build_account(Struct.new(:title)) { def each = raise("Not to be called") }
      contract = build_contract(response: proc { object(:post) { integer :count } })

      expect { contract.respond({ post: account }) }
        .to raise_execution(": Attribute 'post.count' cannot be read, Account has no field 'count'").without_cause
    end

    it "is not a method of every object" do
      contract = build_contract(response: proc { object(:post) { integer :hash } })

      expect { contract.respond({ post: build_account }) }
        .to raise_execution(": Attribute 'post.hash' cannot be read, Account has no field 'hash'")
    end

    it "is not a name that OpenStruct answers with nil" do
      expect { title_contract.respond({ post: open_struct.new(subtitle: "Hello") }) }
        .to raise_execution(": Attribute 'post.title' cannot be read, OpenStruct has no field 'title'")
    end

    it "is not a method of OpenStruct" do
      contract = build_contract(response: proc { object(:post) { string :delete_field } })

      expect { contract.respond({ post: open_struct.new }) }
        .to raise_execution(": Attribute 'post.delete_field' cannot be read, OpenStruct has no field 'delete_field'")
    end

    it "is a method of a delegator or of the object inside of it" do
      presenter = Class.new(SimpleDelegator) { def label = "Post #{title}" }
      contract = build_contract(
        response: proc do
          string :title
          string :label
        end
      )

      expect(contract.respond(presenter.new(Struct.new(:title).new("Hello"))))
        .to eq(title: "Hello", label: "Post Hello")
    end

    it "is a name that respond_to_missing? answers for, also if it is a private method of every object" do
      presenter = Class.new do
        delegate_missing_to :@file

        def initialize(file) = @file = file
      end
      contract = build_contract(response: proc { string :format })

      expect(contract.respond(presenter.new(Struct.new(:format).new("pdf")))).to eq(format: "pdf")
    end

    it "is a method of a direct subclass of Delegator, also if the object inside of it has one of that name" do
      presenter = Class.new(Delegator) do
        def __setobj__(object) = @object = object

        def __getobj__ = @object

        def count = "Own"
      end
      contract = build_contract(
        response: proc do
          string :title
          string :count
        end
      )

      expect(contract.respond(presenter.new(Struct.new(:title).new("Hello")))).to eq(title: "Hello", count: "Own")
    end

    it "is named with the class inside of a delegator if it is not there" do
      expect { title_contract.respond({ post: SimpleDelegator.new(build_account) }) }
        .to raise_execution(": Attribute 'post.title' cannot be read, Account has no field 'title'")
    end

    it "is named with something even if the class has no name" do
      model = Class.new

      expect { title_contract.respond({ post: model.new }) }
        .to raise_execution(": Attribute 'post.title' cannot be read, #{model} has no field 'title'")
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

  describe "a method of an object that fails" do
    let(:contract) { build_contract(response: proc { object(:post) { string :title, :optional } }) }

    it "is Execution with the original error in cause" do
      account = build_account { def title = raise("No connection") }

      expect { contract.respond({ post: account }) }
        .to raise_execution(
          ": Attribute 'post.title' cannot be read, Account#title raised RuntimeError (No connection)"
        ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
    end

    it "is Execution with NoMethodError, not a field that is missing" do
      account = build_account { def title = nil.upcase }

      expect { contract.respond({ post: account }) }
        .to raise_execution(
          ": Attribute 'post.title' cannot be read, " \
          "Account#title raised NoMethodError (undefined method 'upcase' for nil)"
        ).raised_in(__FILE__)
    end

    it "is Execution if respond_to_missing? fails" do
      account = build_account { def respond_to_missing?(name, _all) = name == :title ? raise("No connection") : super }

      expect { contract.respond({ post: account }) }
        .to raise_execution(
          ": Attribute 'post.title' cannot be read, Account#title raised RuntimeError (No connection)"
        ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
    end

    {
      "" => proc { object(:post) { string :title } },
      ", also in an optional group" => proc { object(:post) { object(:_self, :optional) { string :title } } }
    }.each do |title, response|
      it "is Execution with NoMethodError of respond_to_missing?, not a field that is missing#{title}" do
        account = build_account do
          def respond_to_missing?(name, _all) = name == :title ? raise(NoMethodError, "No connection") : super
        end

        expect { build_contract(response:).respond({ post: account }) }
          .to raise_execution(
            ": Attribute 'post.title' cannot be read, Account#title raised NoMethodError (No connection)"
          ).caused_by(NoMethodError, "No connection").raised_in(__FILE__)
      end
    end

    it "is Execution without cause if the error has a status in Rails" do
      account = build_account { def title = raise(ActiveRecord::RecordNotFound, "Couldn't find User") }

      expect { contract.respond({ post: account }) }.to raise_execution(
        ": Attribute 'post.title' cannot be read, " \
        "Account#title raised ActiveRecord::RecordNotFound (Couldn't find User)"
      ).without_cause.raised_in(__FILE__)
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

  describe "a process that has not loaded ActiveRecord::Base" do
    let(:script) do
      <<~RUBY
        require "tmpdir"
        require "rails/all"
        require "treaty"

        class Probe < Rails::Application
          config.root = Dir.tmpdir
          config.eager_load = false
          config.logger = Logger.new(nil)
          config.secret_key_base = "secret"
        end

        Probe.initialize!

        class TestTreaty < Treaty::Action::Base
          version 1 do
            request { string :unused, :optional }
            response(200) { string :title }
            delegate_to ->(params:) { Struct.new(:title).new("Hello") }
          end
        end

        loaded = -> { ActiveRecord.autoload?(:Base).nil? }
        puts loaded.call, TestTreaty.call!(version: "1", params: {}).data[:title], loaded.call
      RUBY
    end

    it "reads the fields and does not load it, so no database has to be configured" do
      expect(run_ruby(script).lines(chomp: true)).to eq(%w[false Hello false])
    end
  end

  describe "how often a field is read" do
    let(:account) do
      build_account do
        def calls = @calls ||= []

        %i[title secret tags].each do |name|
          define_method(name) do
            calls << name
            name == :tags ? ["ruby"] : "Hello"
          end
        end
      end
    end

    it "is once if it is declared and never if it is not" do
      contract = build_contract(
        response: proc do
          object(:post) do
            string :title, :required, transform: ->(value:) { value.upcase }
            array(:tags) { string :_self }
          end
        end
      )

      contract.respond({ post: account })

      expect(account.calls).to eq(%i[title tags])
    end

    it "is once in the root, together with the lambdas that ask for it" do
      contract = build_contract(
        response: proc do
          string :title
          string :label, computed: ->(title:) { title.downcase }
          string :note, computed: ->(title:) { title.upcase }
        end
      )

      contract.respond(account)

      expect(account.calls).to eq(%i[title])
    end

    it "is never if the condition is not met", :aggregate_failures do
      contract = build_contract(
        response: proc do
          string :title
          string :secret, if: ->(title:) { title.empty? }
        end
      )

      expect(contract.respond(account)).to eq(title: "Hello")
      expect(account.calls).to eq(%i[title])
    end

    it "is never if the condition is not met in an optional group", :aggregate_failures do
      contract = build_contract(
        response: proc do
          object(:_self, :optional) do
            string :secret, if: -> { false }
            string :title
          end
        end
      )

      expect(contract.respond(account)).to eq(title: "Hello")
      expect(account.calls).to eq(%i[title])
    end

    it "is once if a lambda takes everything, whatever the condition says", :aggregate_failures do
      contract = build_contract(
        response: proc do
          string :title
          string :secret, if: ->(**attributes) { attributes.key?(:nope) }
        end
      )

      expect(contract.respond(account)).to eq(title: "Hello")
      expect(account.calls).to eq(%i[title secret])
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

  describe "nil in place of params" do
    it "is the same as an empty hash" do
      contract = build_contract(request: proc { integer :page, default: 1 })

      expect(contract.request(nil)).to eq(page: 1)
    end
  end
end
