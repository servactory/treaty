# frozen_string_literal: true

RSpec.describe "Declaration of inventory" do # rubocop:disable RSpec/DescribeClass
  it "rejects a name that is not a symbol" do
    expect { build_inventory { provide "posts" } }.to raise_declaration_error(
      'Inventory name must be a Symbol, got "posts". Use: provide :name, from: :source OR provide :name'
    )
  end

  it "rejects nil as a source" do
    expect { build_inventory { provide :posts, from: nil } }.to raise_declaration_error(
      "Inventory source cannot be nil. Provide a Symbol (method name), Proc/Lambda, or direct value"
    )
  end

  def raise_definition(message)
    raise_with_status(Treaty::Exceptions::Definition, 500, message)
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

  %i[hash method display presence then to_h inspect].each do |name|
    it "rejects the name #{name}, which the service could not read" do
      expect { build_inventory { provide name, from: "Text" } }.to raise_definition(
        "Inventory name '#{name}' is reserved, because `inventory` itself has this method. Use another name"
      )
    end
  end

  it "rejects a misspelled from" do
    expect { build_inventory { provide :posts, form: :load_posts } }
      .to raise_error(an_instance_of(ArgumentError) & have_attributes(message: "unknown keyword: :form"))
  end

  it "rejects a method other than provide" do
    expect { build_inventory(:create) { provid :posts } }.to raise_declaration_error(
      "Unknown method 'provid' in treaty block for action 'create'. Only 'provide' method is supported. " \
      "Use: provide :name, from: :source OR provide :name"
    )
  end
end
