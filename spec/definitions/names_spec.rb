# frozen_string_literal: true

RSpec.describe "Declaration of names" do # rubocop:disable RSpec/DescribeClass
  describe "attribute with a type as an argument" do
    TypeCatalog.types.each do |type|
      it "declares #{type} in the root and in an object" do
        block = TypeCatalog.fetch(type).block
        value = TypeCatalog.fetch(type).valid.first
        contract = build_contract(
          request: proc do
            attribute(:field, type, &block)
            object(:post) { attribute(:field, type, &block) }
          end
        )
        params = { field: value, post: { field: value } }

        expect(contract.request(params)).to eq(params)
      end
    end
  end

  %i[request response].each do |side|
    describe "one result name in a #{side}" do
      it "is allowed for two attributes with conditions" do
        declaration = proc do
          string :title, :optional, as: :name, if: ->(**) { true }
          string :login, :optional, as: :name, unless: ->(**) { true }
        end

        expect { build_contract(side => declaration) }.not_to raise_error
      end

      it "is allowed for attributes of two groups with conditions" do
        declaration = proc do
          object(:_self, if: ->(**) { true }) { string :title, as: :name }
          object(:_self, unless: ->(**) { true }) { string :login, as: :name }
        end

        expect { build_contract(side => declaration) }.not_to raise_error
      end

      it "is allowed for one attribute in two groups with conditions" do
        declaration = proc do
          object(:_self, if: ->(**) { true }) { string :title }
          object(:_self, unless: ->(**) { true }) { string :title }
        end

        expect { build_contract(side => declaration) }.not_to raise_error
      end
    end
  end
end
