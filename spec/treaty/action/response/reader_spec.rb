# frozen_string_literal: true

RSpec.describe Treaty::Action::Response::Reader do
  # A service can return one, so there is no way around the class itself.
  let(:open_struct) { OpenStruct } # rubocop:disable Style/OpenStructUse

  def raise_execution(text)
    raise_with_status(Treaty::Exceptions::Execution, 500, "TestTreaty, version 1#{text}")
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

  describe "an object" do
    let(:contract) { build_contract(response: proc { string :title }) }
    let(:object) { Struct.new(:title).new("Hello") }

    it "gives its fields in an application without Active Record" do
      hide_const("ActiveRecord")

      expect(contract.respond(object)).to eq(title: "Hello")
    end

    it "gives its fields without loading ActiveRecord::Base" do
      stub_const("ActiveRecord", Module.new { autoload :Base, "missing_file" })

      expect(contract.respond(object)).to eq(title: "Hello")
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
end
