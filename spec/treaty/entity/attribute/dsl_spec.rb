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

      expect { inherit(parent) { integer :page, :optional } }.to raise_definition(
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

  describe "on one line" do
    let(:contract) do
      entity = define_entity("ProductEntity") do
        string :kind
        %w[book film].each { |type| object(:_self, if: ->(kind:) { kind == type }) { string :title } }
      end

      build_contract(request: entity)
    end

    it "passes the attribute of every group", :aggregate_failures do
      %w[book film].each do |kind|
        expect(contract.request({ kind:, title: "Dune" })).to eq(kind:, title: "Dune")
      end
    end

    it "requires the attribute of every group", :aggregate_failures do
      %w[book film].each do |kind|
        expect(contract).to reject_request({ kind: })
          .with_message("Attribute 'title' is required but was not provided or is empty")
      end
    end

    it "is an error if a name is declared twice" do
      expect { define_entity { %i[a a].each { |name| string name } } }
        .to raise_definition("Attribute 'a' is already declared at #{__FILE__}:#{__LINE__ - 1}")
    end
  end
end
