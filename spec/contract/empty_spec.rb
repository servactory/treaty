# frozen_string_literal: true

RSpec.describe "A side without attributes" do # rubocop:disable RSpec/DescribeClass
  let(:contract) { build_contract(request: proc {}, response: proc {}) }

  it "passes nothing to the service" do
    expect(contract.request({ admin: true })).to eq({})
  end

  it "returns nothing to the client, whatever the service returned", :aggregate_failures do
    expect(contract.respond({ password: "secret" })).to eq({})
    expect(contract.respond(nil)).to eq({})
  end

  it "passes empty params to the service if there is no request" do
    treaty = define_treaty do
      version 1 do
        response(200) { object(:received, type: Hash) }
        delegate_to ->(params:) { { received: { params: } } }
      end
    end

    expect(treaty.call!(version: "1", params: { admin: true }).data).to eq(received: { params: {} })
  end

  describe "in a response without a block" do
    {
      "nil" => nil,
      "a hash" => { title: "Hello" },
      "an array" => [{ title: "Hello" }],
      "a string" => "Hello",
      "a number" => 1,
      "an object whose method fails" => Class.new { def title = raise("Not to be read") }.new
    }.each do |title, returned|
      it "is an empty hash if the service returned #{title}" do
        treaty = define_treaty do
          version 1 do
            request { string :title }
            response 204
            delegate_to ->(**) { returned }
          end
        end

        result = treaty.call!(version: "1", params: { title: "Hello" })

        expect([result.data, result.status]).to eq([{}, 204])
      end
    end
  end
end
