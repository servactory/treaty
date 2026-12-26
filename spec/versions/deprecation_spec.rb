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
end
