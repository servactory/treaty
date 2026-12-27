# frozen_string_literal: true

RSpec.describe "An error of an option" do # rubocop:disable RSpec/DescribeClass
  failing = ->(**) { raise "No connection" }
  own_message = { message: "Own text" }
  not_integer = 'ArgumentError (invalid value for Integer(): "ten")'
  failing_message = { message: failing }

  let(:no_connection) { ->(**) { raise "No connection" } }
  let(:no_user) { ->(**) { raise ActiveRecord::RecordNotFound, "Couldn't find User" } }

  def build_side(side, type, options)
    build_contract(side => proc { array(:posts) { attribute(:field, type, **options) } })
  end

  def in_response(*texts) = "TestTreaty, version 1, response: #{texts.compact.join('. ')}"

  describe "with a definition whose class has a call method" do
    before { stub_const("Slug", Class.new { def self.call(*) = raise("Called") }) }

    {
      transform: "Option 'transform' for attribute 'title' must be a Proc or Lambda. Got: Slug",
      computed: "Option 'computed' for attribute 'title' must be a Proc or Lambda. Got: Slug",
      if: "Option 'if' for attribute 'title' must be a Proc or Lambda. Got: Slug",
      unless: "Option 'unless' for attribute 'title' must be a Proc or Lambda. Got: Slug",
      as: "Option 'as' for attribute 'title' must be a Symbol. Got: Slug",
      cast: "Option 'cast' for attribute 'title' must be a Symbol. Got: Slug"
    }.each do |option, text|
      it "names the class for #{option} and does not call it" do
        expect { build_contract(request: proc { string :title, option => Slug.new }) }
          .to raise_with_status(Treaty::Exceptions::Definition, 500, text)
      end
    end

    {
      "a class" => -> { Slug },
      "a lambda" => -> { ->(value) { value.start_with?("a") } }
    }.each do |title, format|
      it "shows what is written for format and does not call it: #{title}" do
        format = format.call

        expect { build_contract(request: proc { string :title, format: }) }.to raise_with_status(
          Treaty::Exceptions::Definition,
          500,
          "Unknown format '#{format}' for attribute 'title'. " \
          "Allowed formats: uuid, email, password, duration, date, datetime, time, boolean"
        )
      end
    end
  end

  describe "with a value that does not match" do
    checks = {
      "required" => [
        :string, { required: true }, "", "Attribute 'posts[0].field' is required but was not provided or is empty"
      ],
      "type" => [:integer, {}, "1", "Attribute 'posts[0].field' must be an Integer, got String"],
      "in" => [
        :string, { in: %w[draft] }, "archived", "Attribute 'posts[0].field' must be one of: draft. Got: 'archived'"
      ],
      "format" => [:string, { format: :email }, "ann", "Attribute 'posts[0].field' has invalid email format"],
      "cast" => [
        :string, { cast: :integer }, "ten", "Cast failed for attribute 'posts[0].field' from 'string' to 'integer'",
        not_integer
      ]
    }

    checks.each do |option, (type, options, value, text, error)|
      it "is Validation in a request for #{option}" do
        contract = build_side(:request, type, options)

        expect { contract.request({ posts: [{ field: value }] }) }
          .to raise_with_status(Treaty::Exceptions::Validation, 422, text)
      end

      it "is Execution with the contract and its version in a response for #{option}" do
        contract = build_side(:response, type, options)

        expect { contract.respond({ posts: [{ field: value }] }) }
          .to raise_with_status(Treaty::Exceptions::Execution, 500, in_response(text, error))
      end
    end

    describe "in place of an object" do
      let(:declaration) { proc { array(:posts) { object(:author) { string :name } } } }
      let(:text) { "Attribute 'posts[0].author' must be a Hash (object), got String" }

      it "is Validation in a request" do
        expect { build_contract(request: declaration).request({ posts: [{ author: "Ann" }] }) }
          .to raise_with_status(Treaty::Exceptions::Validation, 422, text)
      end

      it "is Execution in a response" do
        expect { build_contract(response: declaration).respond({ posts: [{ author: "Ann" }] }) }
          .to raise_with_status(Treaty::Exceptions::Execution, 500, in_response(text))
      end
    end

    {
      "required" => [:string, { required: { is: true, **own_message } }, ""],
      "type" => [:object, { type: { is: Hash, **own_message } }, "Hello"],
      "in" => [:string, { in: { in: %w[draft], **own_message } }, "archived"],
      "format" => [:string, { format: { is: :email, **own_message } }, "ann"],
      "cast" => [:string, { cast: { to: :integer, **own_message } }, "ten", not_integer]
    }.each do |option, (type, options, value, error)|
      it "has the own text of #{option} on both sides, after the array in which it is", :aggregate_failures do
        text = "Error in array 'posts' at index 0: Own text"
        data = { posts: [{ field: value }] }

        expect { build_side(:request, type, options).request(data) }
          .to raise_with_status(Treaty::Exceptions::Validation, 422, text)
        expect { build_side(:response, type, options).respond(data) }
          .to raise_with_status(Treaty::Exceptions::Execution, 500, in_response(text, error))
      end
    end

    it "has the own text after the array and the index of the element that is wrong" do
      contract = build_side(:response, :string, { required: { is: true, message: "Own text" } })

      expect(contract).to reject_response({ posts: [{ field: "Hello" }, {}] })
        .with_message(in_response("Error in array 'posts' at index 1: Own text"))
    end

    {
      "required" => [
        :string, { required: { is: true, **failing_message } }, "",
        "Attribute 'posts[0].field' is required but was not provided or is empty"
      ],
      "type" => [
        :object, { type: { is: Hash, **failing_message } }, "Hello",
        "Attribute 'posts[0].field' must be a Hash (object), got String"
      ],
      "in" => [
        :string, { in: { in: %w[draft], **failing_message } }, "archived",
        "Attribute 'posts[0].field' must be one of: draft. Got: 'archived'"
      ],
      "format" => [
        :string, { format: { is: :email, **failing_message } }, "ann",
        "Attribute 'posts[0].field' has invalid email format"
      ],
      "cast" => [
        :string, { cast: { to: :integer, **failing_message } }, "ten",
        "Cast failed for attribute 'posts[0].field' from 'string' to 'integer'", not_integer
      ]
    }.each do |option, (type, options, value, text, error)|
      it "has the usual text on both sides if the message of #{option} fails", :aggregate_failures do
        data = { posts: [{ field: value }] }

        expect { build_side(:request, type, options).request(data) }
          .to raise_with_status(Treaty::Exceptions::Validation, 422, text)
        expect { build_side(:response, type, options).respond(data) }
          .to raise_with_status(Treaty::Exceptions::Execution, 500, in_response(text, error))
      end
    end
  end

  describe "with a lambda that fails" do
    lambdas = {
      transform: [Treaty::Exceptions::Validation, 422, "Transform failed for attribute 'posts[0].field'"],
      computed: [Treaty::Exceptions::Execution, 500, "Computed failed for attribute 'posts[0].field'"],
      default: [Treaty::Exceptions::Execution, 500, "Default failed for attribute 'posts[0].field'"],
      if: [Treaty::Exceptions::Execution, 500, "Conditional evaluation failed for attribute 'posts[0].field'"],
      unless: [Treaty::Exceptions::Execution, 500, "Conditional evaluation failed for attribute 'posts[0].field'"]
    }

    lambdas.each do |option, (exception, status, text)|
      describe "in #{option}" do
        let(:data) { { posts: [{ field: option == :default ? nil : "Hello" }] } }

        it "is #{exception.name.demodulize} in a request" do
          contract = build_side(:request, :string, { required: false, option => no_connection })
          breakdown = be_message_with_place("#{text}. RuntimeError (No connection)", __FILE__)
          message = exception == Treaty::Exceptions::Execution ? breakdown : text

          expect { contract.request(data) }
            .to raise_with_status(exception, status, message).caused_by(RuntimeError, "No connection")
        end

        it "is Execution in a response" do
          contract = build_side(:response, :string, { option => no_connection })

          expect { contract.respond(data) }
            .to raise_with_status(
              Treaty::Exceptions::Execution, 500, in_response(text, "RuntimeError (No connection)")
            ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
        end

        it "is Rejection in a request if the exception has a status in Rails" do
          contract = build_side(:request, :string, { required: false, option => no_user })

          expect { contract.request(data) }
            .to raise_with_status(Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found")
            .caused_by(ActiveRecord::RecordNotFound, "Couldn't find User")
        end

        it "names an exception with a status in the text of a response instead of the cause" do
          contract = build_side(:response, :string, { option => no_user })

          expect { contract.respond(data) }.to raise_with_status(
            Treaty::Exceptions::Execution,
            500,
            in_response("#{text}. ActiveRecord::RecordNotFound (Couldn't find User)")
          ).without_cause.raised_in(__FILE__)
        end
      end
    end

    lambdas.slice(:transform, :computed).each do |option, (_exception, _status, text)|
      describe "in #{option} with a message" do
        let(:data) { { posts: [{ field: "Hello" }] } }

        it "is Execution with that message in a response" do
          contract = build_side(:response, :string, { option => { is: no_connection, message: "Own text" } })

          expect { contract.respond(data) }.to raise_with_status(
            Treaty::Exceptions::Execution,
            500,
            in_response("Error in array 'posts' at index 0: Own text", "RuntimeError (No connection)")
          ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
        end

        it "is Validation with the usual text in a request if the message fails too" do
          message = ->(**) { raise "No translation" }
          contract = build_side(:request, :string, { option => { is: no_connection, message: } })

          expect { contract.request(data) }
            .to raise_with_status(Treaty::Exceptions::Validation, 422, text)
            .caused_by(RuntimeError, "No connection")
        end

        it "is Execution with the usual text in a response if the message fails too" do
          message = ->(**) { raise "No translation" }
          contract = build_side(:response, :string, { option => { is: no_connection, message: } })

          expect { contract.respond(data) }
            .to raise_with_status(
              Treaty::Exceptions::Execution, 500, in_response(text, "RuntimeError (No connection)")
            ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
        end
      end
    end
  end

  describe "with a lambda that fails on a value nobody has checked" do
    lambdas = {
      computed: "Computed failed for attribute 'title'",
      if: "Conditional evaluation failed for attribute 'title'",
      unless: "Conditional evaluation failed for attribute 'title'"
    }

    {
      "an undeclared field" => proc {},
      "an attribute whose condition is not met" => proc { integer :extra, :optional, if: ->(**) { false } }
    }.each do |title, extra|
      lambdas.each do |option, text|
        it "is Execution for #{option} and #{title}" do
          contract = build_contract(
            request: proc do
              instance_eval(&extra)
              string :title, :optional, option => ->(**attributes) { Integer(attributes[:extra]) }
            end
          )

          expect { contract.request({ title: "Hello", extra: "abc" }) }
            .to raise_with_status(
              Treaty::Exceptions::Execution, 500, "#{text}. ArgumentError (invalid value for Integer(): \"abc\")"
            ).caused_by(ArgumentError, 'invalid value for Integer(): "abc"').raised_in(__FILE__)
        end
      end
    end
  end

  describe "with a result that does not suit its own attribute" do
    {
      "a block" => [
        proc { object(:meta, :optional, computed: ->(**) { { kind: 5 } }) { string :kind } },
        "Attribute 'posts[0].meta.kind' must be a String, got Integer"
      ],
      "cast" => [
        proc { string :number, :optional, computed: ->(**) { "abc" }, cast: :integer },
        "Cast failed for attribute 'posts[0].number' from 'string' to 'integer'. " \
        'ArgumentError (invalid value for Integer(): "abc")'
      ]
    }.each do |title, (field, text)|
      it "is Execution about computed in a request: #{title}" do
        contract = build_contract(request: proc { array(:posts, &field) })

        expect { contract.request({ posts: [{}] }) }.to raise_with_status(
          Treaty::Exceptions::Execution,
          500,
          "TestTreaty, version 1: Option 'computed' returned a wrong value. #{text}"
        )
      end

      it "is Execution about the attribute in a response: #{title}" do
        contract = build_contract(response: proc { array(:posts, &field) })

        expect { contract.respond({ posts: [{}] }) }
          .to raise_with_status(Treaty::Exceptions::Execution, 500, in_response(text))
      end
    end

    %i[request response].each do |side|
      it "is Definition in a #{side} for default with a block" do
        contract = build_contract(
          side => proc { array(:posts) { object(:meta, :optional, default: { kind: 5 }) { string :kind } } }
        )

        expect { contract.through(side, { posts: [{}] }) }.to raise_with_status(
          Treaty::Exceptions::Definition,
          500,
          "TestTreaty, version 1: Option 'default' does not match its block. " \
          "Attribute 'posts[0].meta.kind' must be a String, got Integer"
        )
      end
    end
  end

  %i[request response].each do |side|
    it "is Definition in a #{side} if two attributes get one name because the conditions of both are met" do
      contract = build_contract(
        side => proc do
          object :post do
            string :title, as: :name, if: ->(**) { true }
            string :login, as: :name, unless: ->(**) { false }
          end
        end
      )

      expect { contract.through(side, { post: { title: "Hello", login: "ann" } }) }.to raise_with_status(
        Treaty::Exceptions::Definition,
        500,
        "TestTreaty, version 1: Attributes 'post.title' and 'post.login' have the same result name 'name', " \
        "and the conditions of both are met"
      )
    end
  end

  describe "in the log and in Rails.error" do
    let(:log) { StringIO.new }
    let(:subscriber) do
      Class.new do
        attr_reader :reports

        def report(error, handled:, **) = (@reports ||= []) << [error.class, error.message, handled]
      end.new
    end

    before do
      logger = Logger.new(log, formatter: ->(severity, _time, _program, text) { "#{severity} #{text}\n" })
      allow(Rails).to receive(:logger).and_return(logger)
      Rails.error.subscribe(subscriber)
    end

    after { Rails.error.unsubscribe(subscriber) }

    it "is one error line and a handled report if a message fails", :aggregate_failures do
      message = no_connection
      contract = build_contract(request: proc { string :title, required: { is: true, message: } })

      expect(contract).to reject_request({})
      expect(log.string.lines).to contain_exactly(
        a_string_matching(
          /\AERROR Custom message evaluation failed for attribute 'title'\. RuntimeError \(No connection\), .+:\d+/
        )
      )
      expect(subscriber.reports).to eq([[RuntimeError, "No connection", true]])
    end

    {
      "transform" => [{ transform: failing }, "Transform"],
      "computed with a message" => [{ computed: { is: failing, **own_message } }, "Computed"]
    }.each do |title, (options, name)|
      it "is one info line without a report if #{title} fails in a request", :aggregate_failures do
        contract = build_contract(request: proc { string :title, **options })

        expect(contract).to reject_request({ title: "Hello" })
        expect(log.string.lines).to contain_exactly(
          a_string_matching(
            /\AINFO #{name} failed for attribute 'title'\. RuntimeError \(No connection\), .+:\d+/
          )
        )
        expect(subscriber.reports).to be_nil
      end
    end
  end
end
