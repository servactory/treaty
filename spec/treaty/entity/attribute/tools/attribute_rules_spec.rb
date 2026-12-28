# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Tools::AttributeRules do
  let(:object_text) { "has no fields. Declare them in a block, or accept any hash with `object" }

  { "without a block" => nil, "with an empty block" => proc {} }.each do |title, block|
    it "is an error for an object #{title}" do
      expect { build_contract(request: proc { array(:posts) { object(:author, &block) } }) }
        .to raise_definition("Attribute 'posts[].author' #{object_text} :author, type: Hash`")
    end
  end

  it "is an error for an array without a block" do
    expect { build_contract(request: proc { object(:post) { array :tags } }) }.to raise_definition(
      "Attribute 'post.tags' has no elements. Declare them in a block, " \
      "or accept any hashes with `array(:tags) { object :_self, type: Hash }`"
    )
  end

  it "is an error for a group without a block, also with the type option", :aggregate_failures do
    [{}, { type: Hash }].each do |options|
      expect { build_contract(request: proc { object(:post) { object :_self, **options } }) }
        .to raise_definition("Group 'post._self' has no fields. Declare them in a block")
    end
  end

  it "is an error for an element of an array without a block" do
    expect { build_contract(request: proc { array(:rows) { object :_self } }) }
      .to raise_definition("Attribute 'rows[]' #{object_text} :_self, type: Hash`")
  end

  it "is an error for an object with an entity that has no attributes, but not with one that inherits them",
     :aggregate_failures do
    parent = define_entity("PostEntity") { string :title }
    child = stub_const("ChildEntity", Class.new(parent))
    empty = stub_const("EmptyEntity", Class.new(Treaty::Entity::Base))

    expect { build_contract(request: proc { object(:post) { use_entity empty } }) }
      .to raise_definition("Attribute 'post' #{object_text} :post, type: Hash`")
    expect { build_contract(request: proc { object(:post) { use_entity child } }) }.not_to raise_error
  end

  it "is an error for an object whose type names another class than Hash" do
    account = stub_const("Account", Struct.new(:title))

    expect { build_contract(response: proc { object :post, type: account }) }
      .to raise_definition("Attribute 'post' #{object_text} :post, type: Hash`")
  end
end
