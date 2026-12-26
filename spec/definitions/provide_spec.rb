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

  it "rejects a method other than provide" do
    expect { build_inventory(:create) { provid :posts } }.to raise_declaration_error(
      "Unknown method 'provid' in treaty block for action 'create'. Only 'provide' method is supported. " \
      "Use: provide :name, from: :source OR provide :name"
    )
  end
end
