# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Base do
  describe "a message as a lambda" do
    failing = ->(**) { raise "Out of stock" }

    {
      required: [:string, { is: true }, "", { value: "" }],
      type: [:object, { is: Hash }, 1, { value: 1, expected_type: :object, actual_type: Integer }],
      in: [:string, { in: %w[draft] }, "archived", { value: "archived", allowed_values: %w[draft] }],
      format: [:string, { is: :email }, "ann", { value: "ann", format_name: :email }],
      cast: [:string, { to: :integer }, "ten", { value: "ten", from: :string, to: :integer, error: String }],
      transform: [:string, { is: failing }, "Hello", { error: "Out of stock" }],
      computed: [:string, { is: failing }, "Hello", { error: "Out of stock" }]
    }.each do |option, (type, definition, value, details)|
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

    it "gets the real class of a value, while the usual text calls every hash Hash" do
      contract = build_contract(
        response: proc { string :title, type: { message: ->(actual_type:) { actual_type.name } } }
      )

      expect(contract).to reject_response({ title: {}.with_indifferent_access })
        .with_message(a_string_ending_with("ActiveSupport::HashWithIndifferentAccess"))
    end

    it "leaves the usual text if it returns nil" do
      contract = build_contract(request: proc { string :status, in: { in: %w[draft], message: ->(**) {} } })

      expect(contract).to reject_request({ status: "archived" })
        .with_message("Attribute 'status' must be one of: draft. Got: 'archived'")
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
  end

  describe "a message that raises" do
    include_context "with the Rails log"

    let(:error) { RuntimeError.new("No translation") }
    let(:message) do
      error = self.error
      ->(**) { raise error }
    end

    before { allow(Rails.error).to receive(:report) }

    it "is replaced with the usual text and recorded once", :aggregate_failures do
      message = self.message
      contract = build_contract(request: proc { string :status, in: { in: %w[draft], message: } })

      expect(contract).to reject_request({ status: "archived" })
        .with_message("Attribute 'status' must be one of: draft. Got: 'archived'")
      expect(log.string.lines).to contain_exactly(
        start_with("ERROR Custom message evaluation failed for attribute 'status'. RuntimeError (No translation), ")
      )
      expect(Rails.error).to have_received(:report).with(error, handled: true).once
    end

    it "leaves the original error as the cause" do
      message = self.message
      contract = build_contract(request: proc { string :age, cast: { to: :integer, message: } })

      expect { contract.request({ age: "ten" }) }.to raise_with_status(
        Treaty::Exceptions::Validation, 422, "Cast failed for attribute 'age' from 'string' to 'integer'"
      ).caused_by(ArgumentError, 'invalid value for Integer(): "ten"')
    end
  end

  describe "the usual text" do
    it "does not call a value that responds to call" do
      value = Class.new(String) { def call(*) = raise("Called") }.new("archived")
      contract = build_contract(response: proc { string :status, in: %w[draft] })

      expect(contract).to reject_response({ status: value })
        .with_message(a_string_ending_with("Attribute 'status' must be one of: draft. Got: 'archived'"))
    end

    it "does not ask a value for its text if it does not show it" do
      author = stub_const("Author", Class.new { def to_s = raise("No country") }).new
      contract = build_contract(response: proc { string :author })

      expect(contract).to reject_response({ author: })
        .with_message("TestTreaty, version 1, response: Attribute 'author' must be a String, got Author")
    end

    describe "in a translation of the application" do
      around do |example|
        file = File.expand_path("../../../../support/locales/de.yml", __dir__)
        I18n.load_path << file
        I18n.reload!
        I18n.with_locale(:de) { example.run }
      ensure
        I18n.load_path.delete(file)
        I18n.reload!
      end

      it "can show the value that the usual text does not have" do
        contract = build_contract(request: proc { string :contact, format: :email })

        expect(contract).to reject_request({ contact: "ann" }).with_message("'ann' passt nicht zum Format email")
      end

      it "is a breakdown with the error of I18n in cause if it uses a name that the text does not have",
         :aggregate_failures do
        contract = build_contract(request: proc { integer :age })

        expect { contract.request({ age: "30" }) }.to raise_error(Treaty::Exceptions::Execution) { |error|
          expect(error.cause).to be_an_instance_of(I18n::MissingInterpolationArgument)
          expect(error.message).to be_message_with_place(
            "TestTreaty, version 1: Daten nicht lesbar: I18n::MissingInterpolationArgument (#{error.cause.message})",
            %r{/lib/i18n/}
          )
        }
      end
    end
  end
end
