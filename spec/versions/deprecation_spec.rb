# frozen_string_literal: true

RSpec.describe "A deprecated version" do # rubocop:disable RSpec/DescribeClass
  it "is one whose block returns a truthy value other than true" do
    treaty = define_treaty do
      version 1 do
        deprecated { "1.0" }
        request { string :unused, :optional }
        response(200) { string :unused, :optional }
        delegate_to ->(**) { {} }
      end
    end

    expect { treaty.call!(version: "1", params: {}) }.to raise_error(Treaty::Exceptions::Deprecated)
  end

  def define_treaty_with(number = 1, &declaration)
    define_treaty do
      version number do
        instance_eval(&declaration)
        response(200) { string :id }
        delegate_to ->(**) { { id: "1" } }
      end
    end
  end

  def be_switched_off(number = "1")
    raise_with_status(
      Treaty::Exceptions::Deprecated, 410, "Version #{number} is deprecated and cannot be used"
    )
  end

  {
    "a block" => ->(condition) { proc { deprecated(&condition) } },
    "a lambda" => ->(condition) { proc { deprecated(condition) } }
  }.each do |title, declaration|
    it "is found anew on every request if #{title} tells it", :aggregate_failures do
      switched_off = false
      treaty = define_treaty_with(&declaration.call(-> { switched_off }))

      expect(treaty.call!(version: "1", params: {}).data).to eq(id: "1")
      switched_off = true
      expect { treaty.call!(version: "1", params: {}) }.to be_switched_off
      switched_off = nil
      expect(treaty.call!(version: "1", params: {}).data).to eq(id: "1")
    end
  end

  it "is asked once, and only if the request names it or gets it by default", :aggregate_failures do
    called = []
    treaty = define_treaty do
      [1, 2].each do |number|
        version number, default: number == 2 do
          deprecated { (called << number).empty? }
          response 204
          delegate_to ->(**) { {} }
        end
      end
    end

    expect(called).to be_empty
    treaty.call!(version: "1", params: {})
    expect(called).to eq([1])
    treaty.call!(version: nil, params: {})
    expect(called).to eq([1, 2])
  end

  { "1.0" => 1, "2" => "2.0.0" }.each do |requested, declared|
    it "is named as in the contract, version #{declared.inspect} for a request for #{requested}" do
      treaty = define_treaty_with(declared) { deprecated true }

      expect { treaty.call!(version: requested, params: {}) }.to be_switched_off(declared)
    end
  end

  it "is an error of the application if the lambda fails" do
    treaty = define_treaty_with(2) { deprecated { raise "No connection" } }

    expect { treaty.call!(version: "2", params: {}) }.to raise_with_status(
      Treaty::Exceptions::Execution, 500, "Option 'deprecated' of version 2 raised RuntimeError (No connection)"
    ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
  end

  it "rejects the request if the exception of the lambda has a status in Rails" do
    treaty = define_treaty_with { deprecated { raise ActiveRecord::RecordNotFound, "No settings" } }

    expect { treaty.call!(version: "1", params: {}) }
      .to raise_with_status(Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found")
      .caused_by(ActiveRecord::RecordNotFound, "No settings")
  end

  it "is an error of the contract if the block calls a method that does not exist" do
    treaty = define_treaty_with { deprecated { switched_off? } }

    expect { treaty.call!(version: "1", params: {}) }.to raise_with_status(
      Treaty::Exceptions::Definition, 500,
      "Unknown method 'switched_off?' in version 1. " \
      "Available methods: summary, deprecated, request, response, delegate_to"
    )
  end
end
