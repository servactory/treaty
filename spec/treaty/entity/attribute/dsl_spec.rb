# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::DSL do
  describe "a subclass" do
    let(:parent) do
      define_entity("PostEntity") do
        string :title
        string :status, in: %w[draft published]
        integer :views, :optional
      end
    end

    def inherit(entity, name = "ChildEntity", &block)
      stub_const(name, Class.new(entity)).tap { |child| child.class_eval(&block) if block }
    end

    describe "without attributes of its own" do
      let(:child) { inherit(parent) }
      let(:data) { { title: "Hello", status: "draft", views: 1 } }

      it "passes the attributes of the parent in a request" do
        expect(build_contract(request: child).request({ **data, admin: true })).to eq(data)
      end

      it "passes the attributes of the parent in a response" do
        expect(build_contract(response: child).respond({ **data, secret: "x" })).to eq(data)
      end

      it "checks them as the parent does" do
        expect(build_contract(request: child)).to reject_request({ title: "Hello", status: "archived" })
          .with_message("Attribute 'status' must be one of: draft, published. Got: 'archived'")
      end
    end

    describe "with an attribute of its own" do
      let!(:child) { inherit(parent) { string :author } }

      it "adds it after those of the parent" do
        expect(child.info.attributes.keys).to eq(%i[title status views author])
      end

      it "requires those of the parent" do
        expect(build_contract(request: child)).to reject_request({ author: "Ann" })
          .with_message("Attribute 'title' is required but was not provided or is empty")
      end

      it "does not change the parent" do
        expect(parent.info.attributes.keys).to eq(%i[title status views])
      end

      it "does not change another child" do
        expect(inherit(parent, "OtherEntity").info.attributes.keys).to eq(%i[title status views])
      end
    end

    describe "with an attribute of the parent declared again" do
      let!(:child) { inherit(parent) { string :status, :optional, in: %w[archived] } }

      it "uses the new declaration, in the same place", :aggregate_failures do
        contract = build_contract(request: child)

        expect(contract).to reject_request({ title: "Hello", status: "draft" })
          .with_message("Attribute 'status' must be one of: archived. Got: 'draft'")
        expect(contract.request({ title: "Hello", status: "archived" })).to eq(title: "Hello", status: "archived")
        expect(contract.request({ title: "Hello" })).to eq(title: "Hello")
        expect(child.info.attributes.keys).to eq(%i[title status views])
      end

      it "does not change the parent", :aggregate_failures do
        contract = build_contract(request: parent)

        expect(contract).to reject_request({ title: "Hello", status: "archived" }).naming(:status)
        expect(contract.request({ title: "Hello", status: "draft" })).to eq(title: "Hello", status: "draft")
      end
    end

    it "replaces an attribute of the parent with one from another entity" do
      other = define_entity("StatusEntity") { integer :status }
      child = inherit(parent) { use_entity other }

      expect(build_contract(request: child).request({ title: "Hello", status: 1 })).to eq(title: "Hello", status: 1)
    end

    it "keeps the group of the parent next to its own" do
      parent = define_entity("PageEntity") { object(:_self) { integer :page } }
      child = inherit(parent) { object(:_self) { integer :limit } }

      expect(build_contract(request: child).request({ page: 1, limit: 10 })).to eq(page: 1, limit: 10)
    end

    it "does not replace an attribute inside of a group of the parent" do
      parent = define_entity("PageEntity") { object(:_self) { integer :page } }

      expect { inherit(parent) { integer :page, :optional } }.to raise_declaration_error(
        "Attributes 'page' and 'page' have the same result name 'page'. " \
        "Two attributes can share a name only if each has 'if' or 'unless'"
      )
    end

    it "does not take its own group for an attribute of the parent named :_self" do
      parent = define_entity("PageEntity") { string :_self }
      child = inherit(parent) { object(:_self) { integer :limit } }

      expect(build_contract(request: child).request({ _self: "Hello", limit: 10 })).to eq(_self: "Hello", limit: 10)
    end

    describe "of a child" do
      let(:grandchild) do
        child = inherit(parent) { string :author }

        inherit(child, "GrandchildEntity") do
          string :author, :optional
          string :title, transform: ->(value:) { value.upcase }
          string :slug
        end
      end

      it "has the attributes of both" do
        expect(grandchild.info.attributes.keys).to eq(%i[title status views author slug])
      end

      it "replaces attributes of both" do
        expect(build_contract(request: grandchild).request({ title: "Hello", status: "draft", slug: "hello" }))
          .to eq(title: "HELLO", status: "draft", slug: "hello")
      end
    end
  end

  describe "a file that failed once" do
    # Ruby keeps the class after the failure and runs the file in it again.
    let!(:entity) { stub_const("PostEntity", Class.new(Treaty::Entity::Base)) }
    let(:directory) { File.realpath(Dir.mktmpdir) }
    let(:file) { File.join(directory, "post_entity.rb") }
    let(:attributes) do
      <<~RUBY
        string :title
        use_entity AuthorEntity
        object(:_self) { integer :page }
        object(:_self) { integer :limit, as: :per_page }
        object(:_self) { object(:_self) { string :locale } }
        %i[first second].each { |name| object(:_self) { string name } }
        object(:address) { string :city }
      RUBY
    end

    before { define_entity("AuthorEntity") { string :name } }
    after { FileUtils.remove_entry(directory) }

    def load_with(last_attribute)
      File.write(file, "class PostEntity < Treaty::Entity::Base\n#{attributes}#{last_attribute}\nend\n")
      load file
    end

    it "shows the same error again and loads as soon as it is fixed", :aggregate_failures do
      3.times do
        expect { load_with('string :age, cast: "integer"') }.to raise_with_status(
          Treaty::Exceptions::Definition, 500, "Option 'cast' for attribute 'age' must be a Symbol. Got: String"
        )
      end
      load_with("string :age, cast: :integer")

      expect(entity.collection_of_attributes.names)
        .to eq(%i[title name page limit locale first second address age])
    end

    it "is an error if a name is declared on another line, every time", :aggregate_failures do
      2.times do
        expect { load_with("string :title") }.to raise_with_status(
          Treaty::Exceptions::Definition, 500, "Attribute 'title' is already declared at #{file}:2"
        )
      end
    end
  end
end
