# frozen_string_literal: true

RSpec.describe "The :_self name" do # rubocop:disable RSpec/DescribeClass
  describe "as a group of attributes" do
    it "takes them from the root of the params and leaves them there" do
      contract = build_contract(
        request: proc do
          object(:_self) { integer :page }
          object(:filter) { string :title }
        end
      )

      expect(contract.request({ page: 2, filter: { title: "Hello" } })).to eq(page: 2, filter: { title: "Hello" })
    end

    it "keeps the attributes of both groups if there are two" do
      contract = build_contract(
        request: proc do
          object(:_self) { integer :page }
          object(:_self) { string :signature }
        end
      )

      expect(contract.request({ page: 2, signature: "abc" })).to eq(page: 2, signature: "abc")
    end

    it "leaves them in the root of the response" do
      contract = build_contract(
        response: proc do
          object(:_self) { integer :total }
          object(:post) { string :title }
        end
      )

      expect(contract.respond({ total: 1, post: { title: "Hello" } })).to eq(total: 1, post: { title: "Hello" })
    end

    it "blames the missing attribute and not the group" do
      contract = build_contract(response: proc { object(:_self) { string :id, :required } })

      expect(contract).to reject_response({}).naming(:id)
    end
  end

  describe "as an element of an array" do
    TypeCatalog.scalar_types.each do |type|
      describe "of the type #{type}" do
        let(:list) { proc { array(:list) { attribute(:_self, type) } } }
        let(:values) { TypeCatalog.fetch(type).valid }

        it "declares an array of values in a request" do
          expect(build_contract(request: list).request({ list: values })).to eq(list: values)
        end

        it "declares an array of values in a response" do
          expect(build_contract(response: list).respond({ list: values })).to eq(list: values)
        end

        it "checks every element" do
          wrong = TypeCatalog.fetch(type).invalid.first

          expect(build_contract(request: list)).to reject_request({ list: [*values, wrong] })
        end
      end
    end
  end
end
