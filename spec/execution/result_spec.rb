# frozen_string_literal: true

RSpec.describe "The result of a contract" do # rubocop:disable RSpec/DescribeClass
  it "shows data, status and version in inspect" do
    treaty = define_treaty do
      version "2.5" do
        request { string :unused, :optional }
        response(201) { string :title }
        delegate_to ->(**) { { title: "Hello" } }
      end
    end

    expect(treaty.call!(version: "2.5", params: {}).inspect).to include("title", '"Hello"', "201", '"2.5"')
  end
end
