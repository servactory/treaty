# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Base do
  let(:validators) { Treaty::Entity::Attribute::Option::Validators }

  def build(option, type, option_schema)
    option.new(attribute_name: :status, attribute_path: "status", attribute_type: type, option_schema:)
  end

  describe "a message that is a lambda" do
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
end
