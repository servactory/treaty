# frozen_string_literal: true

RSpec.describe "Information about a contract" do # rubocop:disable RSpec/DescribeClass
  it "shows the class of an object as its type option" do
    account_class = Class.new
    contract = define_treaty_with_executor(
      ->(**) { {} },
      response: proc { object(:account, type: account_class) { string :id } }
    )

    expect(contract.info.versions.first.dig(:response, :attributes)).to eq(
      account: {
        type: :object,
        options: { type: { is: account_class, message: nil }, required: { is: false, message: nil } },
        attributes: {
          id: { type: :string, options: { required: { is: false, message: nil } }, attributes: {} }
        }
      }
    )
  end

  describe "with lambdas" do
    let(:called) { [] }
    let(:treaty) do
      names = called
      record = ->(name, value = nil) { value.tap { names << name } }

      define_treaty do
        version 1, default: -> { record.call(:version_default, true) } do
          deprecated { record.call(:version_deprecated, false) }

          request do
            string :title, required: { is: true, message: ->(**) { record.call(:message) } }
            string :slug, :optional, computed: ->(**) { record.call(:computed) }
            string :status, :optional, default: -> { record.call(:default) }
            string :email, :optional, transform: ->(value:) { record.call(:transform, value) }
            string :rating, :optional, if: ->(**) { record.call(:if) }
            string :secret, :optional, unless: ->(**) { record.call(:unless) }
          end
          response(200) { string :id, :optional, computed: ->(**) { record.call(:computed) } }

          delegate_to ->(**) { record.call(:service, {}) }
        end
      end
    end

    it "calls those of the version, but neither the service nor those of attributes" do
      treaty.info

      expect(called.uniq).to contain_exactly(:version_default, :version_deprecated)
    end
  end
end
