# frozen_string_literal: true

RSpec.describe Treaty::Action::Response::Reader do
  include_context "with records"

  let(:author) { RecordCatalog::Author.create!(name: "Ann") }
  let(:post) { RecordCatalog::Post.create!(title: "Hello", author:) }

  def raise_execution(text)
    raise_with_status(Treaty::Exceptions::Execution, 500, "TestTreaty, version 1#{text}")
  end

  describe "the place of a record" do
    it "can be the root" do
      expect(build_contract(response: proc { string :title }).respond(post)).to eq(title: "Hello")
    end

    it "can be another record" do
      contract = build_contract(
        response: proc do
          string :title
          object(:author) { string :name }
        end
      )

      expect(contract.respond(post)).to eq(title: "Hello", author: { name: "Ann" })
    end
  end

  describe "the primary key" do
    it "is read" do
      expect(build_contract(response: proc { integer :id }).respond(post)).to eq(id: post.id)
    end

    it "is read as id if it has another name" do
      country = RecordCatalog::Country.create!(code: "NO")

      expect(build_contract(response: proc { string :id }).respond(country)).to eq(id: "NO")
    end
  end

  describe "a field called like a method of ActiveRecord" do
    %i[destroy errors].each do |name|
      it "is not there, #{name}", :aggregate_failures do
        contract = build_contract(response: proc { object(:post) { attribute name, :string, :optional } })

        expect { contract.respond({ post: }) }.to raise_execution(
          ": Attribute 'post.#{name}' cannot be read, RecordCatalog::Post has no field '#{name}'"
        ).without_cause
        expect(RecordCatalog::Post.exists?(post.id)).to be(true)
      end
    end

    it "is not there if the model makes the attribute private" do
      stub_const("Account", Class.new(RecordCatalog::Post) { private def title = super.upcase })
      contract = build_contract(response: proc { string :title })

      expect { contract.respond(Account.new(title: "Hello")) }
        .to raise_execution(": Attribute 'title' cannot be read, Account has no field 'title'")
    end

    it "is read if the model defines the method itself" do
      model = Class.new(RecordCatalog::Post) { def errors = "None" }

      expect(build_contract(response: proc { string :errors }).respond(model.new)).to eq(errors: "None")
    end
  end

  describe "a method of ActiveRecord::Persistence that the model redefines" do
    let(:contract) { build_contract(response: proc { object(:post) { boolean :destroy } }) }

    trash = Module.new { def destroy = transaction { super } }

    {
      "in its own class" => proc { def destroy = transaction { super } },
      "in a module it prepends" => proc { prepend trash }
    }.each do |title, body|
      it "is not a field and is not called, #{title}", :aggregate_failures do
        stub_const("Account", Class.new(RecordCatalog::Post, &body))
        account = Account.create!(title: "Hello")

        [account, SimpleDelegator.new(account)].each do |object|
          expect { contract.respond({ post: object }) }
            .to raise_execution(": Attribute 'post.destroy' cannot be read, Account has no field 'destroy'")
            .without_cause
        end
        expect(Account.exists?(account.id)).to be(true)
      end
    end

    it "is not a field and is not called if a query gives its name to a column", :aggregate_failures do
      record = RecordCatalog::Post.where(id: post.id).select("id, title, 7 AS destroy").first
      contract = build_contract(response: proc { object(:post) { integer :destroy } })

      [record, SimpleDelegator.new(record)].each do |object|
        expect { contract.respond({ post: object }) }.to raise_execution(
          ": Attribute 'post.destroy' cannot be read, RecordCatalog::Post has no field 'destroy'"
        ).without_cause
      end
      expect(RecordCatalog::Post.exists?(post.id)).to be(true)
    end
  end

  describe "a record in a wrapper that answers through respond_to_missing?" do
    before do
      stub_const("Account", Class.new do
        delegate_missing_to :@post

        def initialize(post) = @post = post

        def label = "Post #{title}"
      end)
    end

    it "is read together with the methods of the wrapper" do
      contract = build_contract(
        response: proc do
          integer :id
          string :label
        end
      )

      expect(contract.respond(Account.new(post))).to eq(id: post.id, label: "Post Hello")
    end

    {
      "by itself" => ->(post) { Account.new(post) },
      "in SimpleDelegator" => ->(post) { SimpleDelegator.new(Account.new(post)) }
    }.each do |title, wrap|
      it "is not destroyed, #{title}", :aggregate_failures do
        contract = build_contract(response: proc { object(:post) { boolean :destroy } })

        expect { contract.respond({ post: wrap.call(post) }) }
          .to raise_execution(": Attribute 'post.destroy' cannot be read, Account has no field 'destroy'")
        expect(RecordCatalog::Post.exists?(post.id)).to be(true)
      end
    end
  end

  describe "a record in a delegator" do
    {
      "SimpleDelegator" => ->(post) { SimpleDelegator.new(post) },
      "a class of DelegateClass" => ->(post) { DelegateClass(RecordCatalog::Post).new(post) }
    }.each do |title, wrap|
      it "is not destroyed, #{title}", :aggregate_failures do
        contract = build_contract(response: proc { object(:post) { boolean :destroy } })

        expect { contract.respond({ post: wrap.call(post) }) }.to raise_execution(
          ": Attribute 'post.destroy' cannot be read, RecordCatalog::Post has no field 'destroy'"
        )
        expect(RecordCatalog::Post.exists?(post.id)).to be(true)
      end
    end

    it "is read together with the methods of the delegator" do
      presenter = Class.new(SimpleDelegator) do
        def title = super.upcase

        def label = "Post #{title}"
      end
      contract = build_contract(
        response: proc do
          integer :id
          string :title
          string :label
        end
      )

      expect(contract.respond(presenter.new(post))).to eq(id: post.id, title: "HELLO", label: "Post HELLO")
    end
  end

  describe "a record loaded without some columns" do
    let(:contract) { build_contract(response: proc { object(:post) { string :title, :optional } }) }

    it "is an error of the attribute that is missing" do
      stub_const("Account", Class.new(RecordCatalog::Post))
      Account.create!(title: "Hello")

      expect { contract.respond({ post: Account.select(:id).first }) }.to raise_execution(
        ": Attribute 'post.title' cannot be read, " \
        "Account#title raised ActiveModel::MissingAttributeError (missing attribute 'title' for Account)"
      ).caused_by(ActiveModel::MissingAttributeError, "missing attribute 'title' for Account")
        .raised_in(%r{/lib/active_model/attribute\.rb\z})
    end

    it "is read if the query calls the column by the name of the attribute" do
      post
      record = RecordCatalog::Post.select("id, 'Computed' AS label").first

      expect(build_contract(response: proc { string :label }).respond(record)).to eq(label: "Computed")
    end
  end

  describe "an association that is nil" do
    it "is nil if the attribute is optional" do
      post.update!(author: nil)
      contract = build_contract(response: proc { object(:post) { object(:author) { string :name } } })

      expect(contract.respond({ post: })).to eq(post: { author: nil })
    end
  end

  describe "a collection of records" do
    let(:optional) { build_contract(response: proc { array(:posts) { string :title } }) }
    let(:required) { build_contract(response: proc { array(:posts, :required) { string :title } }) }

    it "is read from a query" do
      post

      expect(optional.respond({ posts: RecordCatalog::Post.where(title: "Hello") })).to eq(posts: [{ title: "Hello" }])
    end

    it "is rejected if it is empty and the attribute is required" do
      expect { required.respond({ posts: RecordCatalog::Post.where(title: "Nope") }) }.to raise_execution(
        ", response: Attribute 'posts' is required but was not provided or is empty"
      )
    end

    it "takes one query" do
      post
      posts = RecordCatalog::Post.where(title: "Hello")

      expect(RecordCatalog.queries { required.respond({ posts: }) }.size).to eq(1)
    end

    it "is Execution if the query fails", :aggregate_failures do
      posts = RecordCatalog::Post.where("nope = 1")

      expect { optional.respond({ posts: }) }.to raise_error(Treaty::Exceptions::Execution) { |error|
        invalid = error.cause

        expect(invalid).to be_an_instance_of(ActiveRecord::StatementInvalid)
        expect(error.message).to be_message_with_place(
          "TestTreaty, version 1: Service raised ActiveRecord::StatementInvalid (#{invalid.message}) <- " \
          "SQLite3::SQLException (#{invalid.cause.message})",
          %r{/lib/sqlite3/[^/]+\.rb\z}
        )
      }
    end
  end

  describe "a time of a record" do
    it "is accepted as time and as datetime" do
      contract = build_contract(
        response: proc do
          time :created_at
          datetime :updated_at
        end
      )

      expect(contract.respond(post)).to eq(created_at: post.created_at, updated_at: post.updated_at)
    end
  end
end
