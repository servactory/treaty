# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Base do
  let(:validators) { Treaty::Entity::Attribute::Option::Validators }

  def build(option, type, option_schema)
    option.new(attribute_name: :status, attribute_path: "status", attribute_type: type, option_schema:)
  end

  describe "a message as a text" do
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

  describe "a message as a lambda" do
    it "gets only the arguments it names" do
      message = ->(value:) { "No #{value}" }
      validator = build(validators::InclusionValidator, :string, { in: %w[draft], message: })

      expect { validator.validate_value!("archived", build_scope) }
        .to raise_error(Treaty::Exceptions::Validation, "No archived")
    end

    it "gets the real class of a value, while the usual text calls every hash Hash" do
      message = ->(actual_type:) { actual_type.name }
      validator = build(validators::TypeValidator, :string, { is: String, message: })

      expect { validator.validate_value!({}.with_indifferent_access, build_scope) }
        .to raise_error(Treaty::Exceptions::Validation, "ActiveSupport::HashWithIndifferentAccess")
    end

    failing = ->(**) { raise "Out of stock" }
    checks = {
      required: [:string, { is: true }, "", { value: "" }],
      type: [:object, { is: Hash }, 1, { value: 1, expected_type: :object, actual_type: Integer }],
      in: [:string, { in: %w[draft] }, "archived", { value: "archived", allowed_values: %w[draft] }],
      format: [:string, { is: :email }, "ann", { value: "ann", format_name: :email }],
      cast: [
        :string, { to: :integer }, "ten", { value: "ten", from: :string, to: :integer, error: String },
        'ArgumentError (invalid value for Integer(): "ten")'
      ]
    }
    modifiers = {
      transform: [:string, { is: failing }, "Hello", { error: "Out of stock" }, "RuntimeError (Out of stock)"],
      computed: [:string, { is: failing }, "Hello", { error: "Out of stock" }, "RuntimeError (Out of stock)"]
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

    checks.merge(modifiers).each do |option, (type, definition, value, _details, error)|
      it "of #{option} gives the text without taking any arguments", :aggregate_failures do
        declaration = proc { attribute(:field, type, option => { **definition, message: -> { "Own text" } }) }
        text = ["TestTreaty, version 1, response: Own text", error].compact.join(". ")
        text = be_message_with_place(text, __FILE__) if definition[:is].is_a?(Proc)

        expect(build_contract(request: declaration)).to reject_request({ field: value }).with_message("Own text")
        expect(build_contract(response: declaration)).to reject_response({ field: value }).with_message(text)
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

  describe "a message as a lambda that returns something with a call method" do
    field = proc { attribute(:title, :string, required: { is: true, message: -> { Greeting } }) }

    before { stub_const("Greeting", Class.new { def self.call(*) = raise("Called") }) }

    {
      "in the root" => [field, { title: "" }, "Greeting"],
      "in an array" => [
        proc { array(:posts, &field) }, { posts: [{ title: "" }] }, "Error in array 'posts' at index 0: Greeting"
      ]
    }.each do |place, (declaration, data, text)|
      it "shows its name without calling it in a request, #{place}" do
        expect { build_contract(request: declaration).request(data) }
          .to raise_with_status(Treaty::Exceptions::Validation, 422, text)
      end

      it "shows its name without calling it in a response, #{place}" do
        expect { build_contract(response: declaration).respond(data) }
          .to raise_with_status(Treaty::Exceptions::Execution, 500, "TestTreaty, version 1, response: #{text}")
      end
    end

    it "shows the text of an object without calling it" do
      greeting = Class.new do
        def call(*) = raise("Called")
        def to_s = "Enter a title"
      end.new
      contract = build_contract(request: proc { string :title, required: { is: true, message: -> { greeting } } })

      expect { contract.request({ title: "" }) }
        .to raise_with_status(Treaty::Exceptions::Validation, 422, "Enter a title")
    end
  end

  describe "a message that raises" do
    let(:error) { RuntimeError.new("No translation") }
    let(:message) do
      error = self.error
      ->(**) { raise error }
    end
    let(:log) { StringIO.new }

    before do
      logger = Logger.new(log, formatter: ->(severity, _time, _program, text) { "#{severity} #{text}\n" })
      allow(Rails).to receive(:logger).and_return(logger)
      allow(Rails.error).to receive(:report)
    end

    it "is replaced with the usual text and recorded once", :aggregate_failures do
      validator = build(validators::InclusionValidator, :string, { in: %w[draft], message: })

      expect { validator.validate_value!("archived", build_scope) }.to raise_error(
        Treaty::Exceptions::Validation,
        "Attribute 'status' must be one of: draft. Got: 'archived'"
      )
      expect(log.string.lines).to contain_exactly(
        start_with("ERROR Custom message evaluation failed for attribute 'status'. RuntimeError (No translation), ")
      )
      expect(Rails.error).to have_received(:report).with(error, handled: true).once
    end

    it "leaves the original error as the cause", :aggregate_failures do
      modifier = build(Treaty::Entity::Attribute::Option::Modifiers::CastModifier, :string, { to: :integer, message: })

      expect { modifier.transform_value("ten", build_scope) }.to raise_error(
        an_instance_of(Treaty::Exceptions::Validation).and(
          having_attributes(
            message: "Cast failed for attribute 'status' from 'string' to 'integer'",
            cause: an_instance_of(ArgumentError)
          )
        )
      )
    end
  end

  describe "the usual text" do
    it "does not call a value that responds to call" do
      value = Class.new(String) { def call(*) = raise("called") }.new("archived")
      validator = build(validators::InclusionValidator, :string, { in: %w[draft], message: nil })

      expect { validator.validate_value!(value, build_scope) }.to raise_error(
        Treaty::Exceptions::Validation,
        "Attribute 'status' must be one of: draft. Got: 'archived'"
      )
    end
  end

  describe "a message that is not written" do
    it "does not ask a value for its text if the usual one does not show it" do
      author = stub_const("Author", Class.new do
        def to_s = raise(ActiveRecord::RecordNotFound, "Couldn't find Country")
      end).new
      contract = build_contract(response: proc { string :author })

      expect { contract.respond({ author: }) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        "TestTreaty, version 1, response: Attribute 'author' must be a String, got Author"
      )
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

      def translate_report(text)
        I18n.eager_load!
        I18n.backend.store_translations(:de, treaty: { attributes: { options: { message_evaluation_error: text } } })
      end

      {
        "format" => [{ format: :email }, "'ann' passt nicht zum Format email"],
        "cast" => [{ cast: :integer }, "'ann' passt nicht zu integer"]
      }.each do |option, (options, text)|
        it "can show the value that #{option} rejected" do
          contract = build_contract(request: proc { string :contact, **options })

          expect { contract.request({ contact: "ann" }) }
            .to raise_with_status(Treaty::Exceptions::Validation, 422, text)
        end
      end

      it "is a breakdown if a value of the service cannot be shown" do
        author = stub_const("Author", Class.new do
          def to_s = raise(ActiveRecord::RecordNotFound, "No country")
        end).new
        contract = build_contract(response: proc { string :author })

        expect { contract.respond({ author: }) }.to raise_with_status(
          Treaty::Exceptions::Execution,
          500,
          "TestTreaty, version 1: Daten nicht lesbar: ActiveRecord::RecordNotFound (No country)"
        ).without_cause.raised_in(__FILE__)
      end

      it "is a refusal if a result of transform cannot be shown and its exception has a status" do
        age = Class.new { def to_s = raise(ActiveRecord::RecordNotFound, "No age") }.new
        contract = build_contract(request: proc { string :age, transform: ->(**) { age }, cast: :integer })

        expect { contract.request({ age: "30" }) }
          .to raise_with_status(Treaty::Exceptions::Rejection, 404, "Abgelehnt: Not Found")
          .caused_by(ActiveRecord::RecordNotFound, "No age")
      end

      it "is a breakdown if a result of transform cannot be shown" do
        age = Class.new { def to_s = raise("No age") }.new
        contract = build_contract(request: proc { string :age, transform: ->(**) { age }, cast: :integer })

        expect { contract.request({ age: "30" }) }.to raise_with_status(
          Treaty::Exceptions::Execution,
          500,
          "TestTreaty, version 1: Daten nicht lesbar: RuntimeError (No age) <- " \
          "ArgumentError (Translation missing: de.treaty.attributes.modifiers.cast.invalid_value)"
        ).caused_by(RuntimeError, "No age").raised_in(__FILE__)
      end

      {
        "allowed_values" => [{ in: { in: %w[draft published], message: -> { raise "No message" } } },
                             "archived", "draft, published", "'field' ist nicht draft, published"],
        "expected_type" => [{ type: { message: -> { raise "No message" } } },
                            1, "string", "'1' ist kein String"]
      }.each do |name, (options, value, shown, text)|
        it "can show #{name} in the report about a failed message", :aggregate_failures do
          translate_report("Kein Text: %{#{name}}")
          allow(Rails.logger).to receive(:error)
          contract = build_contract(request: proc { string :field, **options })

          expect { contract.request({ field: value }) }
            .to raise_with_status(Treaty::Exceptions::Validation, 422, text)
          expect(Rails.logger)
            .to have_received(:error).once.with(start_with("Kein Text: #{shown}. RuntimeError (No message), "))
        end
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
