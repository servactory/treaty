# frozen_string_literal: true

RSpec.describe "A value whose own method fails" do # rubocop:disable RSpec/DescribeClass
  # Every method is one that Treaty calls by itself: no attribute of the contract names it.
  failing = {
    "nil? of an object" => [Object, :nil?, proc { string :field }],
    "== of an object" => [Object, :==, proc { string :field, cast: :integer }],
    "empty? of a string" => [String, :empty?, proc { string :field, :required }],
    "class of an object" => [Object, :class, proc { string :field }],
    "respond_to? of an object" => [Object, :respond_to?, proc { object(:field) { string :id } }]
  }

  def build_value(parent, method, error)
    Class.new(parent) { define_method(method) { |*| raise error } }.new
  end

  def raise_breakdown(error)
    text = "TestTreaty, version 1: Checking the data raised #{error}"

    raise_with_status(Treaty::Exceptions::Execution, 500, text)
  end

  failing.except("respond_to? of an object").each do |title, (parent, method, response)|
    describe "in a response, #{title}" do
      let(:contract) { build_contract(response:) }

      it "is a breakdown without a cause if the exception has a status" do
        error = ActiveRecord::RecordNotFound.new("No country")

        expect { contract.respond({ field: build_value(parent, method, error) }) }
          .to raise_breakdown("ActiveRecord::RecordNotFound (No country)").without_cause.raised_in(__FILE__)
      end

      it "is a breakdown if the exception is a refusal" do
        error = Treaty::Exceptions::Failure.new("Already paid")

        expect { contract.respond({ field: build_value(parent, method, error) }) }
          .to raise_breakdown("Treaty::Exceptions::Failure (Already paid)").without_cause.raised_in(__FILE__)
      end

      it "is a breakdown if the exception has no status" do
        expect { contract.respond({ field: build_value(parent, method, RuntimeError.new("No country")) }) }
          .to raise_breakdown("RuntimeError (No country)").caused_by(RuntimeError, "No country").raised_in(__FILE__)
      end
    end
  end

  sources = %i[computed default].product(failing.except("empty? of a string").to_a)
  sources.each do |option, (title, (parent, method, block))|
    describe "from #{option} in a request, #{title}" do
      def request_with(option, value, block)
        contract = build_contract(
          request: proc { object(:post, :optional, option => -> { { field: value } }, &block) }
        )

        contract.request({})
      end

      it "is a refusal if the exception has a status" do
        value = build_value(parent, method, ActiveRecord::RecordNotFound.new("No country"))

        expect { request_with(option, value, block) }
          .to raise_with_status(Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found")
          .caused_by(ActiveRecord::RecordNotFound, "No country")
      end

      it "is a breakdown if the exception has no status" do
        value = build_value(parent, method, RuntimeError.new("No country"))

        expect { request_with(option, value, block) }
          .to raise_breakdown("RuntimeError (No country)").caused_by(RuntimeError, "No country").raised_in(__FILE__)
      end
    end
  end

  it "keeps the backtrace of the exception and names it in the log if it rejects a request", :aggregate_failures do
    allow(Rails.logger).to receive(:info)
    error = ActiveRecord::RecordNotFound.new("No country")
    value = build_value(Object, :==, error)
    contract = build_contract(
      request: proc { object(:post, computed: -> { { age: value } }) { string :age, cast: :integer } }
    )

    expect { contract.request({}) }.to raise_error(Treaty::Exceptions::Rejection) { |rejection|
      expect(rejection.cause).to equal(error)
      expect(error.backtrace.first).to include(__FILE__)
    }
    expect(Rails.logger).to have_received(:info).once.with(
      start_with(
        "TestTreaty, version 1: Checking the data raised " \
        "ActiveRecord::RecordNotFound (No country), "
      )
    )
  end

  describe "next to the errors of Treaty itself" do
    before { allow(Rails.logger).to receive(:info) }

    it "leaves a rejected request as it is", :aggregate_failures do
      contract = build_contract(request: proc { string :title })

      expect { contract.request({ title: "" }) }.to raise_with_status(
        Treaty::Exceptions::Validation, 422, "Attribute 'title' is required but was not provided or is empty"
      ).without_cause
      expect(Rails.logger).not_to have_received(:info)
    end

    it "leaves a wrong response as it is" do
      contract = build_contract(response: proc { string :id })

      expect { contract.respond({ id: 1 }) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        "TestTreaty, version 1, response: Attribute 'id' must be a String, got Integer"
      ).without_cause
    end
  end
end
