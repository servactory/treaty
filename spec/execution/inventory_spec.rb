# frozen_string_literal: true

RSpec.describe "Inventory of a service" do # rubocop:disable RSpec/DescribeClass
  let(:controller_class) do
    Class.new do
      attr_reader :loads

      def initialize(author = "Ann")
        @author = author
        @loads = 0
      end

      def posts = ["Post by #{@author}"]

      def load_posts
        @loads += 1
        ["Loaded post"]
      end

      %i[format test open].each { |name| define_method(name) { "own #{name}" } }

      private

      def drafts = ["Draft"]
    end
  end
  let(:controller) { controller_class.new }

  def read(inventory, context: controller, executor: :lambda)
    value = nil
    service = ExecutorCatalog.build(executor) do |_params, provided|
      value = yield(provided)
      {}
    end

    define_treaty_with_executor(service).call!(version: "1", params: {}, context:, inventory:)

    value
  end

  describe "source" do
    it "is the controller method with the same name" do
      expect(read(build_inventory { provide :posts }, &:posts)).to eq(["Post by Ann"])
    end

    it "can be a private controller method" do
      expect(read(build_inventory { provide :drafts }, &:drafts)).to eq(["Draft"])
    end

    it "can be a controller method with another name" do
      expect(read(build_inventory { provide :posts, from: :load_posts }, &:posts)).to eq(["Loaded post"])
    end

    it "can be a lambda that runs in the controller" do
      inventory = build_inventory { provide :posts, from: -> { posts + drafts } }

      expect(read(inventory, &:posts)).to eq(["Post by Ann", "Draft"])
    end

    ["Text", 3, false].each do |value|
      it "can be the value #{value.inspect}" do
        expect(read(build_inventory { provide :setting, from: value }, &:setting)).to eq(value)
      end
    end

    %i[format test open].each do |name|
      it "can have the name #{name}, which Kernel has too" do
        expect(read(build_inventory { provide name }, &name)).to eq("own #{name}")
      end
    end
  end

  {
    "a controller method" => :load_posts,
    "a lambda" => -> { load_posts }
  }.each do |title, source|
    describe "whose source is #{title}" do
      let(:inventory) { build_inventory { provide :posts, from: source } }

      it "does not call the source if the service does not read the value", :aggregate_failures do
        expect(read(inventory) { "The service has been called" }).to eq("The service has been called")
        expect(controller.loads).to eq(0)
      end

      it "calls the source once if the service reads the value twice", :aggregate_failures do
        values = read(inventory) { |provided| [provided.posts, provided.posts] }

        expect(values).to eq([["Loaded post"], ["Loaded post"]])
        expect(controller.loads).to eq(1)
      end

      it "calls the source once if the service reads all values and then one of them", :aggregate_failures do
        values = read(inventory) { |provided| [provided.posts, provided.to_h, provided.to_h, provided.posts] }

        expect(values).to eq([["Loaded post"], { posts: ["Loaded post"] }, { posts: ["Loaded post"] }, ["Loaded post"]])
        expect(controller.loads).to eq(1)
      end

      it "knows its names without calling the source", :aggregate_failures do
        known = read(inventory) do |provided|
          [provided.respond_to?(:posts), provided.respond_to?(:comments), provided.inspect]
        end

        expect(known).to match([true, false, a_string_including("posts")])
        expect(controller.loads).to eq(0)
      end
    end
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

  [nil, false].each do |value|
    it "keeps #{value.inspect} for to_h", :aggregate_failures do
      calls = 0
      inventory = build_inventory { provide :author, from: -> { value.tap { calls += 1 } } }

      expect(read(inventory) { |provided| [provided.author, provided.to_h] }).to eq([value, { author: value }])
      expect(calls).to eq(1)
    end
  end

  it "shows only names in inspect, also after a value has been read" do
    inventory = build_inventory { provide :token, from: "secret" }

    expect(read(inventory) { |provided| provided.token && provided.inspect })
      .to eq("#<Treaty::Action::Executor::Inventory items=[:token]>")
  end

  it "does not accept arguments" do
    inventory = build_inventory { provide :posts }

    expect { read(inventory) { |provided| provided.posts(1) } }.to raise_with_status(
      Treaty::Exceptions::Execution, 500, "TestTreaty, version 1: Service raised ArgumentError"
    ).caused_by(ArgumentError, "wrong number of arguments (given 1, expected 0)")
  end

  it "does not share values between requests" do
    values = []
    service = ExecutorCatalog.build(:lambda) do |_params, provided|
      values << provided.posts
      {}
    end
    treaty = define_treaty_with_executor(service)

    %w[Ann Bob].each do |author|
      treaty.call!(
        version: "1", params: {}, context: controller_class.new(author), inventory: build_inventory { provide :posts }
      )
    end

    expect(values).to eq([["Post by Ann"], ["Post by Bob"]])
  end

  %i[class lambda].each do |executor|
    it "raises Execution if #{ExecutorCatalog.fetch(executor).title} reads an unknown name" do
      inventory = build_inventory do
        provide :posts
        provide :drafts
      end

      expect { read(inventory, executor:, &:comments) }.to raise_error(
        Treaty::Exceptions::Execution, "Inventory item 'comments' not found. Available items: posts, drafts"
      )
    end
  end
end
