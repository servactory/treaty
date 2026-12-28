# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Base do
  let(:failing) { ->(**) { raise "No connection" } }
  let(:refused) { ->(**) { raise ActiveRecord::RecordNotFound, "Couldn't find User" } }

  # Declares an attribute `field` with these options.
  def declare(**options) = proc { string :field, :optional, **options }

  def in_response(text) = "TestTreaty, version 1, response: #{text}"

  describe "with a value that does not match" do
    {
      "required" => [{ required: true }, "", "Attribute 'posts[0].field' is required but was not provided or is empty"],
      "type" => [{}, 1, "Attribute 'posts[0].field' must be a String, got Integer"],
      "in" => [{ in: %w[draft] }, "sent", "Attribute 'posts[0].field' must be one of: draft. Got: 'sent'"],
      "format" => [{ format: :email }, "ann", "Attribute 'posts[0].field' has invalid email format"],
      "cast" => [
        { cast: :integer }, "ten", "Cast failed for attribute 'posts[0].field' from 'string' to 'integer'"
      ]
    }.each do |option, (options, value, text)|
      it "is Validation in a request for #{option}" do
        contract = build_contract(request: proc { array(:posts) { string :field, **options } })

        expect { contract.request({ posts: [{ field: value }] }) }
          .to raise_with_status(Treaty::Exceptions::Validation, 422, text)
      end
    end

    it "is Execution with the contract, its version and the cause in a response" do
      contract = build_contract(response: proc { string :age, cast: :integer })

      expect { contract.respond({ age: "ten" }) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        in_response(
          "Cast failed for attribute 'age' from 'string' to 'integer'. " \
          "ArgumentError (invalid value for Integer(): \"ten\")"
        )
      ).caused_by(ArgumentError, 'invalid value for Integer(): "ten"')
    end

    it "has the own text after the array and the index of the element that is wrong" do
      contract = build_contract(
        response: proc do
          array(:posts) { object(:author) { string :name, required: { is: true, message: "Own text" } } }
        end
      )

      expect(contract).to reject_response({ posts: [{ author: { name: "Ann" } }, { author: { id: 1 } }] })
        .with_message(in_response("Error in array 'posts' at index 1: Own text"))
    end
  end

  describe "with a lambda that fails" do
    {
      computed: "Computed failed for attribute 'field'",
      default: "Default failed for attribute 'field'",
      if: "Conditional evaluation failed for attribute 'field'",
      unless: "Conditional evaluation failed for attribute 'field'"
    }.each do |option, text|
      it "is Execution in a request for #{option}" do
        contract = build_contract(request: declare(option => failing))

        expect { contract.request({}) }
          .to raise_with_status(Treaty::Exceptions::Execution, 500, "#{text}. RuntimeError (No connection)")
          .caused_by(RuntimeError, "No connection").raised_in(__FILE__)
      end
    end

    it "is Execution in a response, also for transform" do
      contract = build_contract(response: declare(transform: failing))

      expect { contract.respond({ field: "Hello" }) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        in_response("Transform failed for attribute 'field'. RuntimeError (No connection)")
      ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
    end

    it "is Execution with the own text in a response" do
      contract = build_contract(response: declare(computed: { is: failing, message: "Own text" }))

      expect { contract.respond({}) }
        .to raise_with_status(Treaty::Exceptions::Execution, 500, in_response("Own text. RuntimeError (No connection)"))
        .caused_by(RuntimeError, "No connection").raised_in(__FILE__)
    end

    it "is Rejection in a request if the exception has a status in Rails" do
      contract = build_contract(request: declare(transform: refused))

      expect { contract.request({ field: "Hello" }) }
        .to raise_with_status(Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found")
        .caused_by(ActiveRecord::RecordNotFound, "Couldn't find User")
    end

    it "names an exception with a status in the text of a response instead of the cause" do
      contract = build_contract(response: declare(transform: refused))

      expect { contract.respond({ field: "Hello" }) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        in_response(
          "Transform failed for attribute 'field'. ActiveRecord::RecordNotFound (Couldn't find User)"
        )
      ).without_cause.raised_in(__FILE__)
    end
  end

  describe "with a result that does not suit its own attribute" do
    it "is Execution about computed in a request" do
      contract = build_contract(
        request: proc { array(:posts) { object(:meta, computed: ->(**) { { kind: 5 } }) { string :kind } } }
      )

      expect { contract.request({ posts: [{ id: 1 }] }) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        "TestTreaty, version 1: Option 'computed' returned a wrong value. " \
        "Attribute 'posts[0].meta.kind' must be a String, got Integer"
      )
    end

    it "is Execution about the attribute itself in a response" do
      contract = build_contract(response: declare(computed: ->(**) { "ten" }, cast: :integer))

      expect { contract.respond({}) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        in_response(
          "Cast failed for attribute 'field' from 'string' to 'integer'. " \
          "ArgumentError (invalid value for Integer(): \"ten\")"
        )
      )
    end

    it "is Definition for default" do
      contract = build_contract(
        request: proc { object(:meta, :optional, default: -> { "none" }) { string :kind } }
      )

      expect { contract.request({}) }.to raise_definition(
        "TestTreaty, version 1: Option 'default' does not match its block. " \
        "Attribute 'meta' must be a Hash (object), got String"
      )
    end
  end

  describe "in the log" do
    include_context "with the Rails log"

    it "is one info line with the usual text if transform fails in a request", :aggregate_failures do
      contract = build_contract(request: declare(transform: { is: failing, message: "Own text" }))

      expect(contract).to reject_request({ field: "Hello" })
      expect(log.string.lines).to contain_exactly(
        a_string_matching(/\AINFO Transform failed for attribute 'field'\. RuntimeError \(No connection\), .+:\d+/)
      )
    end
  end
end
