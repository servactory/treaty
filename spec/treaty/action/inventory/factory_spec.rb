# frozen_string_literal: true

RSpec.describe Treaty::Action::Inventory::Factory do
  it "rejects a name that is not a symbol" do
    expect { build_inventory { provide "posts" } }.to raise_definition(
      'Inventory name must be a Symbol, got "posts". Use: provide :name, from: :source OR provide :name'
    )
  end

  it "rejects nil as a source" do
    expect { build_inventory { provide :posts, from: nil } }.to raise_definition(
      "Inventory source cannot be nil. Provide a Symbol (method name), Proc/Lambda, or direct value"
    )
  end

  it "rejects an empty name" do
    expect { build_inventory { provide :"" } }
      .to raise_definition('Inventory name must be a non-empty Symbol, got :""')
  end

  it "rejects a name that is taken" do
    inventory = proc do
      provide :posts
      provide :posts, from: :drafts
    end

    expect { build_inventory(:create, &inventory) }
      .to raise_definition("Inventory item 'posts' is already declared in treaty block for action 'create'")
  end

  it "rejects a name that every object has, because the service could not read it" do
    expect { build_inventory { provide :hash, from: "Text" } }.to raise_definition(
      "Inventory name 'hash' is reserved, because `inventory` itself has this method. Use another name"
    )
  end

  it "does not take the question of `puts` and `flatten` about `to_ary` for an unknown method" do
    expect { build_inventory { [self].flatten } }.not_to raise_error
  end

  it "rejects a method other than provide" do
    expect { build_inventory(:create) { provid :posts } }.to raise_definition(
      "Unknown method 'provid' in treaty block for action 'create'. Only 'provide' method is supported. " \
      "Use: provide :name, from: :source OR provide :name"
    )
  end
end
