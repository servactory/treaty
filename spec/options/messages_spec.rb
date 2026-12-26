# frozen_string_literal: true

RSpec.describe "The message of an option" do # rubocop:disable RSpec/DescribeClass
  describe "as a text" do
    it_behaves_like "an option on every level", :string, { required: { is: true, message: "Enter a title" } },
                    rejects: [nil], message: "Enter a title"
    it_behaves_like "an option on every level", :object, { type: { is: Hash, message: "Send an object" } },
                    rejects: ["Hello"], message: "Send an object"
    it_behaves_like "an option on every level", :string, { in: { in: %w[draft], message: "Choose a status" } },
                    rejects: ["archived"], message: "Choose a status"

    describe "from an entity" do
      it_behaves_like "an option on every level", :string, { required: { is: true, message: "Enter a title" } },
                      rejects: [nil], message: "Enter a title", entity: true
      it_behaves_like "an option on every level", :object, { type: { is: Hash, message: "Send an object" } },
                      rejects: ["Hello"], message: "Send an object", entity: true
      it_behaves_like "an option on every level", :string, { in: { in: %w[draft], message: "Choose a status" } },
                      rejects: ["archived"], message: "Choose a status", entity: true
    end
  end

  describe "as a lambda" do
    failing = ->(**) { raise "Out of stock" }
    checks = {
      required: [:string, { is: true }, "", { value: "" }],
      type: [:object, { is: Hash }, 1, { value: 1, expected_type: :object, actual_type: Integer }],
      in: [:string, { in: %w[draft] }, "archived", { value: "archived", allowed_values: %w[draft] }],
      format: [:string, { is: :email }, "ann", { value: "ann", format_name: :email }],
      cast: [:string, { to: :integer }, "ten", { value: "ten", from: :string, to: :integer, error: String }]
    }
    modifiers = {
      transform: [:string, { is: failing }, "Hello", { error: "Out of stock" }],
      computed: [:string, { is: failing }, "Hello", { error: "Out of stock" }]
    }

    checks.merge(modifiers).each do |option, (type, definition, value, details)|
      it "of #{option} receives attribute, #{details.keys.join(', ')} and gives the text", :aggregate_failures do
        received = nil
        message = lambda do |**arguments|
          received = arguments
          "Own text"
        end
        contract = build_contract(request: proc { attribute(:field, type, option => { **definition, message: }) })

        expect(contract).to reject_request({ field: value }).with_message("Own text")
        expect(received).to match(attribute: :field, **details)
      end
    end

    {
      transform: "Transform failed for attribute 'field'",
      computed: "Computed failed for attribute 'field'"
    }.each do |option, text|
      it "of #{option} leaves the usual text and the cause if it returns nil" do
        failed = ->(**) { raise "Out of stock" }
        contract = build_contract(request: proc { string :field, option => { is: failed, message: ->(**) {} } })

        expect { contract.request({ field: "Hello" }) }
          .to raise_with_status(Treaty::Exceptions::Validation, 422, text).caused_by(RuntimeError, "Out of stock")
      end
    end

    checks.merge(modifiers).each do |option, (type, definition, value, _details)|
      it "of #{option} gives the text without taking any arguments", :aggregate_failures do
        declaration = proc { attribute(:field, type, option => { **definition, message: -> { "Own text" } }) }

        expect(build_contract(request: declaration)).to reject_request({ field: value }).with_message("Own text")
        expect(build_contract(response: declaration)).to reject_response({ field: value })
          .with_message("TestTreaty, version 1, response: Own text")
      end
    end

    checks.each do |option, (type, definition, value, _details)|
      it "of #{option} gives a part of the text in a response" do
        message = ->(attribute:, **) { "Check #{attribute}" }
        contract = build_contract(response: proc { attribute(:field, type, option => { **definition, message: }) })

        expect(contract).to reject_response({ field: value }).with_message(a_string_including("Check field"))
      end

      it "of #{option} leaves the usual text if it returns nil" do
        message = ->(**) {}
        contract = build_contract(request: proc { attribute(:field, type, option => { **definition, message: }) })

        expect(contract).to reject_request({ field: value }).naming(:field)
      end
    end
  end
end
