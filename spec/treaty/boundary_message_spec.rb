# frozen_string_literal: true

RSpec.describe Treaty::Boundary do
  describe "the message of Execution" do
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

    describe "of a service that rescues a breakdown and raises its own error" do
      def call(treaty, **)
        treaty.call!(version: "1", params: {}, **)
      end

      def message_of(treaty, **)
        execution_of { call(treaty, **) }.message
      end

      def broken_treaty
        define_treaty_with_executor(->(**) { raise "No rate" }, name: "BrokenTreaty")
      end

      def treaty_around(nested, name)
        service = lambda do |**|
          call(nested)
        rescue Treaty::Exceptions::Execution
          raise IOError, "#{name} failed"
        end

        define_treaty_with_executor(service, name:)
      end

      it "names every error once if a nested contract has failed", :aggregate_failures do
        message = message_of(treaty_around(broken_treaty, "OuterTreaty"))

        expect(message).to be_message_with_place(
          "OuterTreaty, version 1: Service raised IOError (OuterTreaty failed) <- " \
          "Treaty::Exceptions::Execution (#{message_of(broken_treaty)})",
          __FILE__
        )
        expect(message.scan("No rate").size).to eq(1)
      end

      it "names every error once if contracts are nested three levels deep", :aggregate_failures do
        names = %w[InnerTreaty MiddleTreaty OuterTreaty]
        message = message_of(names.reduce(broken_treaty) { |nested, name| treaty_around(nested, name) })

        expect(["No rate", *names.map { |name| "#{name} failed" }].map { |text| message.scan(text).size }).to all(eq(1))
        expect(message.scan(" <- ").size).to eq(3)
      end

      it "names every error once if a source of provide has failed", :aggregate_failures do
        service = lambda do |inventory:, **|
          inventory.rate
        rescue Treaty::Exceptions::Execution
          raise IOError, "No price"
        end
        inventory = build_inventory { provide :rate, from: -> { raise "No rate" } }
        message = message_of(define_treaty_with_executor(service), inventory:)

        expect(message).to start_with(
          "TestTreaty, version 1: Service raised IOError (No price) <- " \
          "Treaty::Exceptions::Execution (Inventory item 'rate' raised RuntimeError (No rate), #{__FILE__}:"
        )
        expect(message.scan("No rate").size).to eq(1)
      end

      it "names every error once if a `default:` of a nested contract is wrong", :aggregate_failures do
        nested = define_treaty_with_executor(
          -> {},
          request: proc { object(:filter, default: -> { { age: "ten" } }) { string :age, cast: :integer } },
          name: "NestedTreaty"
        )
        service = lambda do |**|
          call(nested)
        rescue Treaty::Exceptions::Definition
          raise IOError, "No filter"
        end
        message = message_of(define_treaty_with_executor(service))

        expect(message).to start_with(
          "TestTreaty, version 1: Service raised IOError (No filter) <- " \
          "Treaty::Exceptions::Definition (NestedTreaty, version 1: Option 'default' does not match its block. "
        )
        expect(message.scan("ArgumentError").size).to eq(1)
      end
    end

    describe "of a service that raises a breakdown itself" do
      def message_after(breakdown)
        service = lambda do |**|
          raise KeyError, "key not found: :id"
        rescue KeyError
          begin
            raise breakdown, "Sync is broken"
          rescue Treaty::Exceptions::Execution
            raise IOError, "closed"
          end
        end

        execution_of { define_treaty_with_executor(service).call!(version: "1", params: {}) }.message
      end

      it "leaves out what an Execution was caused by: its text has to name it" do
        expect(message_after(Treaty::Exceptions::Execution)).to be_message_with_place(
          "TestTreaty, version 1: Service raised IOError (closed) <- Treaty::Exceptions::Execution (Sync is broken)",
          __FILE__
        )
      end

      it "names what a subclass of Execution was caused by" do
        broken = stub_const("SyncBroken", Class.new(Treaty::Exceptions::Execution))

        expect(message_after(broken)).to be_message_with_place(
          "TestTreaty, version 1: Service raised IOError (closed) <- SyncBroken (Sync is broken) <- " \
          "KeyError (key not found: :id)",
          __FILE__
        )
      end
    end
  end
end
