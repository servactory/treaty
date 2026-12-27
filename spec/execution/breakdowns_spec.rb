# frozen_string_literal: true

RSpec.describe "The message of Execution" do # rubocop:disable RSpec/DescribeClass
  def execution_of
    yield
    nil
  rescue Treaty::Exceptions::Execution => e
    e
  end

  def place_of(line)
    /\A, #{Regexp.escape(__FILE__)}:#{line}:in [^\n]+\z/
  end

  def respond(response, data)
    execution_of { build_contract(response:).respond(data) }
  end

  shared_examples "a breakdown" do |text, cause|
    it "names the original error with its text" do
      expect(error.message).to start_with(text)
    end

    it "ends with the place of the original error and nothing else" do
      expect(error.message.delete_prefix(text)).to match(line ? place_of(line) : /\A\z/)
    end

    if cause
      it "keeps the original error in cause and has a backtrace of its own", :aggregate_failures do
        expect(error.cause).to be_an_instance_of(cause)
        expect(error.backtrace.first).to include("/lib/treaty/boundary.rb:")
      end
    else
      it "has no cause and keeps the backtrace of the original error", :aggregate_failures do
        expect(error.cause).to be_nil
        expect(error.backtrace.first).not_to include("/lib/treaty/boundary.rb:")
      end
    end
  end

  describe "of a service" do
    let(:line) { __LINE__ + 1 }
    let(:service) { ->(**) { {}.fetch(:id) } }
    let(:error) { execution_of { define_treaty_with_executor(service).call!(version: "1", params: {}) } }

    it_behaves_like "a breakdown", "TestTreaty, version 1: Service raised KeyError (key not found: :id)", KeyError
  end

  describe "of a source of provide" do
    let(:line) { __LINE__ + 1 }
    let(:source) { -> { {}.fetch(:id) } }
    let(:error) do
      source = self.source
      inventory = build_inventory { provide :posts, from: source }
      treaty = define_treaty_with_executor(->(inventory:, **) { inventory.posts })

      execution_of { treaty.call!(version: "1", params: {}, inventory:) }
    end

    it_behaves_like "a breakdown", "Inventory item 'posts' raised KeyError (key not found: :id)", KeyError
  end

  describe "of `computed:` in a response" do
    let(:line) { __LINE__ + 1 }
    let(:error) { respond(proc { string :title, computed: ->(**) { raise "No connection" } }, {}) }

    it_behaves_like "a breakdown",
                    "TestTreaty, version 1, response: Computed failed for attribute 'title'. " \
                    "RuntimeError (No connection)",
                    RuntimeError
  end

  describe "of a method of an object" do
    let(:line) { __LINE__ + 1 }
    let(:value) { Class.new { def ==(_other) = raise(NoMethodError, "No currency") }.new }
    let(:error) { respond(proc { string :price, cast: :integer }, { price: value }) }

    it_behaves_like "a breakdown",
                    "TestTreaty, version 1: Checking the data raised NoMethodError (No currency)", NoMethodError
  end

  describe "of `cast:` in a response, where no line of the application has failed" do
    let(:line) { nil }
    let(:error) { respond(proc { string :age, cast: :integer }, { age: "ten" }) }

    it_behaves_like "a breakdown",
                    "TestTreaty, version 1, response: Cast failed for attribute 'age' from 'string' to 'integer'. " \
                    'ArgumentError (invalid value for Integer(): "ten")',
                    ArgumentError
  end

  describe "of a nested contract that rejects its request" do
    let(:nested) { define_treaty_with_executor(-> {}, request: proc { string :title }, name: "NestedTreaty") }
    let(:line) { __LINE__ + 1 }
    let(:service) { ->(**) { nested.call!(version: "1", params: {}) } }
    let(:error) { execution_of { define_treaty_with_executor(service).call!(version: "1", params: {}) } }

    it_behaves_like "a breakdown",
                    "TestTreaty, version 1: Service raised Treaty::Exceptions::Validation " \
                    "(Attribute 'title' is required but was not provided or is empty)"
  end

  describe "of `if:`" do
    let(:line) { __LINE__ + 1 }
    let(:condition) { ->(**) { raise NoMethodError, "No user" } }
    let(:error) do
      condition = self.condition

      execution_of { build_contract(request: proc { string :title, if: condition }).request({ title: "Hello" }) }
    end

    it_behaves_like "a breakdown",
                    "Conditional evaluation failed for attribute 'title'. NoMethodError (No user)", NoMethodError
  end
end
