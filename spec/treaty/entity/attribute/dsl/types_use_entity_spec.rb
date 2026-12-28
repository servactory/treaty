# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::DSL::Types, "#use_entity" do
  let(:author) do
    define_entity("AuthorEntity") do
      string :name
      string :email, format: :email
    end
  end

  it "adds the attributes to those around it and leaves the entity as it is", :aggregate_failures do
    author = self.author
    post = define_entity("PostEntity") do
      string :title
      use_entity author
      integer :views, :optional
    end
    data = { title: "Hello", name: "Ann", email: "ann@example.com", views: 1 }

    expect(build_contract(request: post).request({ **data, admin: true })).to eq(data)
    expect(author.info.attributes.keys).to eq(%i[name email])
  end

  describe "in the block of an object or an array" do
    let(:text) { "In the block of an object or an array, use_entity can be combined only with another use_entity. " }

    it "is an error after an attribute" do
      author = self.author
      request = proc do
        object :post do
          string :title
          use_entity author
        end
      end

      expect { build_contract(request:) }
        .to raise_definition("#{text}Cannot call use_entity after defining other attributes.")
    end

    it "is an error before an attribute" do
      author = self.author
      request = proc do
        array :posts do
          use_entity author
          string :title
        end
      end

      expect { build_contract(request:) }
        .to raise_definition("#{text}Cannot define attributes after calling use_entity.")
    end
  end

  describe "with something else in place of an entity" do
    let(:text) { "expects a Treaty::Entity::Base subclass, got" }

    { "another class" => [String, "Class: String"], "a name of a class" => ["PostEntity", "String: PostEntity"] }
      .each do |title, (value, shown)|
        it "is an error for #{title}" do
          expect { define_entity { use_entity value } }.to raise_definition("use_entity #{text} #{shown}")
        end
      end

    it "is an error in a request and in a response", :aggregate_failures do
      shown = "Class: Treaty::Entity::Base"

      expect { define_treaty { version(1) { request Treaty::Entity::Base } } }
        .to raise_definition("Request #{text} #{shown}")
      expect { define_treaty { version(1) { response 200, Treaty::Entity::Base } } }
        .to raise_definition("Response #{text} #{shown}")
    end
  end
end
