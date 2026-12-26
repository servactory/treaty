# frozen_string_literal: true

RSpec.describe "Array type" do # rubocop:disable RSpec/DescribeClass
  it_behaves_like "a type", :array

  describe "null among the elements" do
    it "stays in its place if the element is optional" do
      contract = build_contract(request: proc { array(:tags) { string :_self, :optional } })

      expect(contract.request({ tags: ["ruby", nil, "rails"] })).to eq(tags: ["ruby", nil, "rails"])
    end

    it "is rejected if the element is required" do
      contract = build_contract(request: proc { array(:tags) { string :_self, :required } })

      expect(contract).to reject_request({ tags: ["ruby", nil] })
    end

    it "is rejected if the element has attributes" do
      contract = build_contract(request: proc { array(:posts) { string :title, :optional } })

      expect(contract).to reject_request({ posts: [{ title: "Hello" }, nil] })
    end
  end

  describe "array of arrays" do
    let(:contract) { build_contract(request: proc { array(:matrix) { array(:_self) { integer :_self } } }) }

    it "passes to the service" do
      expect(contract.request({ matrix: [[1, 2], [3]] })).to eq(matrix: [[1, 2], [3]])
    end

    it "is rejected if an inner element is of a wrong class" do
      expect(contract).to reject_request({ matrix: [[1, 2], ["3"]] })
    end
  end
end
