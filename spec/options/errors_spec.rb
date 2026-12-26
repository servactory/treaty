# frozen_string_literal: true

RSpec.describe "An error of an option in a response" do # rubocop:disable RSpec/DescribeClass
  failing = ->(**) { raise "No connection" }

  {
    "type" => [:integer, {}, "1", "Attribute 'posts[0].field' must be an Integer, got String"],
    "required" => [
      :string, { required: true }, "", "Attribute 'posts[0].field' is required but was not provided or is empty"
    ],
    "in" => [
      :string, { in: %w[draft] }, "archived", "Attribute 'posts[0].field' must be one of: draft. Got: 'archived'"
    ],
    "format" => [:string, { format: :email }, "ann", "Attribute 'posts[0].field' has invalid email format"],
    "cast" => [
      :string, { cast: :integer }, "ten", "Cast failed for attribute 'posts[0].field' from 'string' to 'integer'"
    ],
    "transform" => [:string, { transform: failing }, "Hello", "Transform failed for attribute 'posts[0].field'"],
    "computed" => [:string, { computed: failing }, "Hello", "Computed failed for attribute 'posts[0].field'"],
    "default" => [:string, { default: -> { raise "No connection" } }, nil,
                  "Default failed for attribute 'posts[0].field'"],
    "if" => [:string, { if: failing }, "Hello", "Conditional evaluation failed for attribute 'posts[0].field'"],
    "unless" => [:string, { unless: failing }, "Hello", "Conditional evaluation failed for attribute 'posts[0].field'"]
  }.each do |option, (type, options, value, text)|
    it "is Execution with the contract, its version and the path for #{option}" do
      contract = build_contract(response: proc { array(:posts) { attribute(:field, type, **options) } })

      expect(contract).to reject_response({ posts: [{ field: value }] })
        .with_message("TestTreaty, version 1, response: #{text}")
    end
  end

  it "has the own text of the option after the array in which it is" do
    contract = build_contract(
      response: proc { array(:posts) { string :title, required: { is: true, message: "Enter a title" } } }
    )

    expect(contract).to reject_response({ posts: [{ title: "Hello" }, {}] })
      .with_message("TestTreaty, version 1, response: Error in array 'posts' at index 1: Enter a title")
  end

  it "does not keep an exception with a status in Rails as the cause" do
    contract = build_contract(
      response: proc { string :author, transform: ->(**) { raise ActiveRecord::RecordNotFound, "Couldn't find User" } }
    )

    expect { contract.respond({ author: "1" }) }.to raise_error(
      an_instance_of(Treaty::Exceptions::Execution).and(
        having_attributes(
          message: "TestTreaty, version 1, response: Transform failed for attribute 'author'. " \
                   "ActiveRecord::RecordNotFound (Couldn't find User)",
          cause: nil
        )
      )
    )
  end
end
