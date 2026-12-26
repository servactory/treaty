# frozen_string_literal: true

RSpec.describe "Integer type" do # rubocop:disable RSpec/DescribeClass
  it_behaves_like "a type", :integer

  { "0" => 0, "a negative number" => -5 }.each do |title, number|
    it "takes #{title} for a required attribute as a value" do
      contract = build_contract(
        request: proc { integer :balance, :required },
        response: proc { integer :balance, :required }
      )

      result = contract.call(params: { balance: number }, returns: { balance: number })

      expect([contract.calls, result.data]).to eq([[{ balance: number }], { balance: number }])
    end
  end
end
