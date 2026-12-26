# frozen_string_literal: true

RSpec.describe "What an error blames" do # rubocop:disable RSpec/DescribeClass
  describe "the class of the value" do
    let(:contract) { build_contract(request: proc { string :title }) }

    { true => "TrueClass", false => "FalseClass" }.each do |value, class_name|
      it "is #{class_name} for #{value}" do
        expect(contract).to reject_request({ title: value })
          .with_message("Attribute 'title' must be a String, got #{class_name}")
      end
    end
  end

  describe "the first wrong attribute in the order of declaration" do
    let(:contract) do
      build_contract(
        request: proc do
          string :title, :required
          integer :views
          string :status, in: %w[draft published]
          string :email, format: :email
        end
      )
    end

    {
      title: {},
      views: { title: "Hello" },
      status: { title: "Hello", views: 1 },
      email: { title: "Hello", views: 1, status: "draft" }
    }.each do |blamed, valid|
      it "is #{blamed} after #{valid.size} valid ones" do
        wrong = { email: "ann", status: "archived", views: "1", title: "" }

        expect(contract).to reject_request(wrong.merge(valid)).naming(blamed)
      end
    end
  end
end
