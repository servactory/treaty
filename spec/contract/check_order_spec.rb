# frozen_string_literal: true

RSpec.describe "The order of checks" do # rubocop:disable RSpec/DescribeClass
  # The lambdas fail on a wrong value, so a message about the value shows that it was checked before they ran.
  {
    "a condition in an object and the attribute it reads, declared later in the root" => [
      proc do
        object(:post) { string :title, :optional, if: ->(kind:) { kind.start_with?("a") } }
        string :kind
      end,
      { post: { title: "Hello" }, kind: 1 },
      "Attribute 'kind' must be a String, got Integer"
    ],
    "computed in an object and the attribute it reads, declared later in the root" => [
      proc do
        object :cart do
          integer :price
          integer :total, :optional, computed: ->(cart:, rate:) { cart[:price] * rate }
        end
        integer :rate
      end,
      { cart: { price: 2 }, rate: "3" },
      "Attribute 'rate' must be an Integer, got String"
    ],
    "a condition in an object and the attribute it reads in the next object" => [
      proc do
        object(:a) { string :title, :optional, if: ->(b:) { b[:n].positive? } }
        object(:b) { integer :n }
      end,
      { a: { title: "Hello" }, b: { n: "1" } },
      "Attribute 'b.n' must be an Integer, got String"
    ],
    "computed in an element and the next element" => [
      proc do
        array :items do
          integer :price
          integer :total, :optional, computed: ->(items:) { items.sum { |item| item[:price] } }
        end
      end,
      { items: [{ price: 2 }, { price: "3" }] },
      "Attribute 'items[1].price' must be an Integer, got String"
    ],
    "computed and an attribute whose condition is met" => [
      proc do
        object(:a) { integer :total, :optional, computed: ->(b:) { b[:m] + 1 } }
        object(:b) { integer :m, if: ->(**) { true } }
      end,
      { a: { total: 0 }, b: { m: "1" } },
      "Attribute 'b.m' must be an Integer, got String"
    ],
    "computed and an attribute that cast cannot convert" => [
      proc do
        integer :offset, :optional, computed: ->(page:) { Integer(page) * 10 }
        string :page, cast: :integer
      end,
      { page: "abc" },
      "Cast failed for attribute 'page' from 'string' to 'integer'"
    ],
    "a condition and an attribute in an earlier object whose own condition is met" => [
      proc do
        object(:a, if: ->(**) { true }) { integer :n, if: ->(**) { true } }
        string :title, :optional, if: ->(a:) { a[:n].positive? }
      end,
      { a: { n: "1" }, title: "Hello" },
      "Attribute 'a.n' must be an Integer, got String"
    ]
  }.each do |title, (request, params, message)|
    it "puts the attribute first: #{title}" do
      expect(build_contract(request:)).to reject_request(params).with_message(message)
    end
  end

  it "puts an attribute that cast cannot convert before the condition that reads it" do
    contract = build_contract(
      request: proc do
        string :title, :optional, if: ->(page:) { Integer(page).positive? }
        string :page, cast: :integer
      end
    )

    expect(contract).to reject_request({ title: "Hello", page: "abc" })
      .with_message("Cast failed for attribute 'page' from 'string' to 'integer'")
  end

  it "puts an attribute without a condition first, even if it is declared later" do
    contract = build_contract(
      request: proc do
        integer :views, if: ->(**) { true }
        integer :page
      end
    )

    expect(contract).to reject_request({ views: "1", page: "2" })
      .with_message("Attribute 'page' must be an Integer, got String")
  end
end
