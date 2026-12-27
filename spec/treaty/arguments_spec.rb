# frozen_string_literal: true

RSpec.describe Treaty::Arguments do
  let(:known) { { title: "Hello", page: 1 } }

  def call(callable, *)
    described_class.call(callable, known, *)
  end

  describe "keyword arguments" do
    it "passes only the ones a lambda names" do
      expect(call(->(title:) { title })).to eq("Hello")
    end

    it "passes everything to **" do
      expect(call(->(**attributes) { attributes })).to eq(title: "Hello", page: 1)
    end

    it "passes the rest to ** next to a named one" do
      expect(call(->(title:, **rest) { [title, rest] })).to eq(["Hello", { page: 1 }])
    end

    it "passes an optional one that was sent" do
      expect(call(->(title: "None") { title })).to eq("Hello")
    end

    it "keeps the default of an optional one that was not sent" do
      expect(call(->(limit: 10) { limit })).to eq(10)
    end

    it "leaves an unknown required one to Ruby" do
      expect { call(->(title:, limit:) { [title, limit] }) }.to raise_error(ArgumentError, "missing keyword: :limit")
    end

    it "leaves a positional one next to a named one to Ruby" do
      expect { call(->(attributes, title:) { [attributes, title] }) }
        .to raise_error(ArgumentError, /wrong number of arguments \(given 0, expected 1/)
    end

    {
      "an optional positional one" => ->(page = nil, title:) { [title, page] },
      "a block" => ->(title:, &page) { [title, page] }
    }.each do |kind, callable|
      it "does not pass the one whose name belongs to #{kind}" do
        expect(call(callable)).to eq(["Hello", nil])
      end
    end

    it "passes a value whose `==` is true for everything" do
      value = Class.new { def ==(_other) = true }.new

      expect(described_class.call(->(title:) { title }, { title: value })).to be(value)
    end

    it "reads them from a proc" do
      expect(call(proc { |title:| title })).to eq("Hello")
    end
  end

  describe "no arguments" do
    it "calls a lambda with nothing" do
      expect(call(-> { :called })).to eq(:called)
    end

    it "calls a method with nothing" do
      service = Class.new { def self.call = :called }

      expect(call(service)).to eq(:called)
    end
  end

  describe "a positional argument" do
    {
      "a lambda with one argument" => ->(attributes) { attributes },
      "a lambda with an optional argument" => ->(attributes = nil) { attributes },
      "a proc" => proc { |attributes| attributes },
      "a method" => Class.new { def self.call(attributes) = attributes }
    }.each do |title, callable|
      it "is the whole hash for #{title}" do
        expect(call(callable)).to eq(title: "Hello", page: 1)
      end

      it "is an empty hash for #{title} if nothing was sent" do
        expect(described_class.call(callable, {})).to eq({})
      end
    end

    it "is the whole hash for *args", :aggregate_failures do
      callable = ->(*arguments) { arguments }

      expect(call(callable)).to eq([{ title: "Hello", page: 1 }])
      expect(described_class.call(callable, {})).to eq([{}])
    end
  end

  describe "the called object" do
    it "is called by the given method" do
      service = Class.new { def self.perform(title:) = "performed #{title}" }

      expect(call(service, :perform)).to eq("performed Hello")
    end

    it "can be an instance with `call`" do
      service = Class.new { def call(page:) = page }.new

      expect(call(service)).to eq(1)
    end

    it "can be a method of another object" do
      service = Class.new { def self.perform(title:) = title }

      expect(call(service.method(:perform))).to eq("Hello")
    end

    it "can be a delegator to a lambda with keyword arguments" do
      expect(call(SimpleDelegator.new(->(title:, page:) { [title, page] }))).to eq(["Hello", 1])
    end

    it "can be a class with its own `parameters`" do
      service = Class.new do
        def self.parameters = raise("not the parameters of the method")
        def self.call(title:) = title
      end

      expect(call(service)).to eq("Hello")
    end

    it "can have its own `method`", :aggregate_failures do
      service = Class.new do
        class << self
          attr_accessor :method

          def call(title:) = title
        end
      end
      callable = Class.new do
        def method = :upcase
        def call(title:, **) = title.public_send(method)
      end.new

      expect(call(service)).to eq("Hello")
      expect(call(callable)).to eq("HELLO")
      expect(call(SimpleDelegator.new(callable))).to eq("HELLO")
    end

    it "can answer through method_missing, which gets everything" do
      service = Class.new do
        def self.method_missing(name, **arguments) = name == :call ? arguments : super
        def self.respond_to_missing?(name, all = false) = name == :call || super
      end

      expect(call(service)).to eq(title: "Hello", page: 1)
    end
  end

  {
    "a positional argument" => ->(attributes) { attributes.clear && attributes.store(:added, 1) },
    "*args" => ->(*arguments) { arguments.first.clear && arguments.first.store(:added, 1) },
    "**" => ->(**attributes) { attributes.clear && attributes.store(:added, 1) }
  }.each do |title, callable|
    it "gives #{title} a hash that can be changed without changing what is known" do
      [known, {}].each do |hash|
        expect { described_class.call(callable, hash) }.not_to(change(hash, :to_a))
      end
    end
  end

  describe "known arguments that are not a hash" do
    let(:known) do
      Class.new do
        def key?(name) = %i[title page].include?(name)
        def fetch(name) = name == :title ? "Hello" : yield
        def to_h = { title: "Hello" }
      end.new
    end

    it "passes nil for a required one that was not sent" do
      expect(call(->(title:, page:) { [title, page] })).to eq(["Hello", nil])
    end

    it "keeps the default of an optional one that was not sent" do
      expect(call(->(page: 1) { page })).to eq(1)
    end

    it "passes nil for a required one that was not sent next to **" do
      expect(call(->(page:, **rest) { [page, rest] })).to eq([nil, { title: "Hello" }])
    end

    it "are not collected for named ones", :aggregate_failures do
      allow(known).to receive(:to_h)

      expect(call(->(title:, page:, limit: 10) { [title, page, limit] })).to eq(["Hello", nil, 10])
      expect(known).not_to have_received(:to_h)
    end

    it "leaves one that was not sent out of **" do
      expect(call(->(**attributes) { attributes })).to eq(title: "Hello")
    end

    it "leaves an unknown one to Ruby" do
      expect { call(->(limit:) { limit }) }.to raise_error(ArgumentError, "missing keyword: :limit")
    end

    it "passes only what was sent as a hash" do
      expect(call(->(attributes) { attributes })).to eq(title: "Hello")
    end
  end
end
