# frozen_string_literal: true

RSpec.describe "Loading of contracts" do # rubocop:disable RSpec/DescribeClass
  it "accepts every contract and entity of the sandbox at once" do
    expect { Rails.application.eager_load! }.not_to raise_error
  end
end
