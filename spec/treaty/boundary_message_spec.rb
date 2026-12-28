# frozen_string_literal: true

RSpec.describe Treaty::Boundary do
  describe "the message of Execution" do
    def message_of(treaty)
      treaty.call!(version: "1", params: {})
      nil
    rescue Treaty::Exceptions::Execution => e
      e.message
    end

    def treaty_around(nested, name)
      service = lambda do |**|
        nested.call!(version: "1", params: {})
      rescue Treaty::Exceptions::Execution
        raise IOError, "#{name} failed"
      end

      define_treaty_with_executor(service, name:)
    end

    it "ends without a place if no line of the application has failed" do
      contract = build_contract(response: proc { string :age, cast: :integer })

      expect(contract).to reject_response({ age: "ten" }).with_message(
        "TestTreaty, version 1, response: Cast failed for attribute 'age' from 'string' to 'integer'. " \
        'ArgumentError (invalid value for Integer(): "ten")'
      )
    end

    it "names every error once if a service rescues a breakdown of a nested contract and raises its own error",
       :aggregate_failures do
      broken = define_treaty_with_executor(->(**) { raise "No rate" }, name: "BrokenTreaty")
      message = message_of(treaty_around(treaty_around(broken, "MiddleTreaty"), "OuterTreaty"))

      expect(message).to start_with("OuterTreaty, version 1: Service raised IOError (OuterTreaty failed) <- ")
      expect(["No rate", "MiddleTreaty failed", " <- "].map { |text| message.scan(text).size }).to eq([1, 1, 2])
    end

    it "names every error once if a `default:` of a nested contract is wrong", :aggregate_failures do
      nested = define_treaty_with_executor(
        -> {},
        request: proc { object(:filter, default: -> { { age: "ten" } }) { string :age, cast: :integer } },
        name: "NestedTreaty"
      )
      service = lambda do |**|
        nested.call!(version: "1", params: {})
      rescue Treaty::Exceptions::Definition
        raise IOError, "No filter"
      end
      message = message_of(define_treaty_with_executor(service))

      expect(message).to start_with("TestTreaty, version 1: Service raised IOError (No filter) <- ")
      expect(message.scan("ArgumentError").size).to eq(1)
    end
  end
end
