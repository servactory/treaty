# frozen_string_literal: true

RSpec.describe Treaty::Action::Executor::Inventory do
  let(:controller_class) do
    Class.new do
      attr_reader :loads

      def initialize
        @loads = 0
      end

      def posts = ["Post"]

      def load_posts
        @loads += 1
        ["Loaded post"]
      end

      def format = "pdf"

      private

      def drafts = ["Draft"]
    end
  end

  let(:controller) { controller_class.new }

  def read(inventory)
    value = nil
    service = lambda do |inventory:|
      value = yield(inventory)
      {}
    end

    define_treaty_with_executor(service).call!(version: "1", params: {}, context: controller, inventory:)

    value
  end

  describe "source" do
    it "is the controller method with the same name" do
      expect(read(build_inventory { provide :posts }, &:posts)).to eq(["Post"])
    end

    it "can be a private controller method" do
      expect(read(build_inventory { provide :drafts }, &:drafts)).to eq(["Draft"])
    end

    it "can be a controller method with another name" do
      expect(read(build_inventory { provide :posts, from: :load_posts }, &:posts)).to eq(["Loaded post"])
    end

    it "can be a lambda that runs in the controller" do
      inventory = build_inventory { provide :posts, from: -> { posts + drafts } }

      expect(read(inventory, &:posts)).to eq(%w[Post Draft])
    end

    it "can be a value, also false" do
      expect(read(build_inventory { provide :setting, from: false }, &:setting)).to be(false)
    end

    it "can have the name format, which Kernel has too" do
      expect(read(build_inventory { provide :format }, &:format)).to eq("pdf")
    end
  end

  it "is known by its name without calling the source", :aggregate_failures do
    known = read(build_inventory { provide :posts, from: :load_posts }) do |provided|
      [provided.respond_to?(:posts), provided.respond_to?(:comments), provided.inspect]
    end

    expect(known).to eq([true, false, "#<Treaty::Action::Executor::Inventory items=[:posts]>"])
    expect(controller.loads).to eq(0)
  end

  it "gives all values in to_h and calls every source once, also those that the service has already read" do
    calls = Hash.new(0)
    inventory = build_inventory do
      provide :posts, from: -> { ["Post"].tap { calls[:posts] += 1 } }
      provide :author, from: -> { "Ann".tap { calls[:author] += 1 } }
      provide :page, from: 3
    end

    values = read(inventory) { |provided| [provided.posts, provided.to_h, provided.author] }

    expect([*values, calls]).to eq(
      [["Post"], { posts: ["Post"], author: "Ann", page: 3 }, "Ann", { posts: 1, author: 1 }]
    )
  end

  it "calls a lambda that returns nil once", :aggregate_failures do
    calls = 0
    inventory = build_inventory do
      provide :author, from: lambda {
        calls += 1
        nil
      }
    end

    expect(read(inventory) { |provided| [provided.author, provided.author] }).to eq([nil, nil])
    expect(calls).to eq(1)
  end

  it "raises Execution if the service reads an unknown name" do
    inventory = build_inventory do
      provide :posts
      provide :drafts
    end

    expect { read(inventory, &:comments) }.to raise_error(
      Treaty::Exceptions::Execution, "Inventory item 'comments' not found. Available items: posts, drafts"
    )
  end
end
