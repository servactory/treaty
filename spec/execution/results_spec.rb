# frozen_string_literal: true

RSpec.describe "The result of a class" do # rubocop:disable RSpec/DescribeClass
  def answer(result)
    service = ExecutorCatalog.build(:class) { result }

    define_treaty_with_executor(service, response: proc { string :id }).call!(version: "1", params: {}).data
  end

  it "is data of an object that has it" do
    report_class = Class.new do
      def id = "of the report"
      def data = { id: "of the data" }
    end

    expect(answer(report_class.new)).to eq(id: "of the data")
  end

  it "is data of a struct that has it" do
    report = Struct.new(:id, :data).new("of the report", { id: "of the data" })

    expect(answer(report)).to eq(id: "of the data")
  end

  it "is data of the result of another contract" do
    result = build_contract(response: proc { string :id }, name: "OtherTreaty").call(returns: { id: "of the other" })

    expect(answer(result)).to eq(id: "of the other")
  end
end
