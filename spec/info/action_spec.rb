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

  describe "with several groups on one level" do
    let(:paid) { ->(plan:) { plan == "paid" } }
    let(:declaration) do
      paid = self.paid

      proc do
        string :plan
        object(:_self, :optional, if: paid) { string :card_number }
        object :_self, :optional, unless: paid do
          string :coupon
          object(:_self) { string :locale }
          object(:_self) { string :zone }
        end
      end
    end

    def option(value)
      { is: value, message: nil }
    end

    def field(required, **options)
      { type: :string, options: { required: option(required), **options }, attributes: {} }
    end

    def group(required, attributes)
      { type: :object, options: { required: option(required) }, attributes: }
    end

    it "shows one group with the attributes of all and the options they share", :aggregate_failures do
      contract = define_treaty_with_executor(->(**) { {} }, request: declaration, response: declaration)
      version = contract.info.versions.first

      { request: true, response: false }.each do |side, required|
        inner = group(required, locale: field(required), zone: field(required))

        expect(version.dig(side, :attributes)).to eq(
          plan: field(required),
          _self: group(false, card_number: field(required), coupon: field(required), _self: inner)
        )
      end
    end

    it "shows an attribute that stands in two groups with the options they share" do
      paid = self.paid
      entity = define_entity do
        object(:_self, if: paid) { string :note, in: %w[a], as: :text }
        object(:_self, unless: paid) { string :note, in: %w[b], as: :text }
      end

      expect(entity.info.attributes).to eq(_self: group(true, note: field(true, as: option(:text))))
    end
  end

  it "gives options that cannot be changed", :aggregate_failures do
    contract = define_treaty_with_executor(
      ->(**) { {} },
      request: proc do
        string :status, in: %w[draft]
        object(:_self) { string :title }
        object(:_self) { string :slug }
      end
    )
    options = ->(name) { contract.info.versions.first.dig(:request, :attributes, name, :options) }

    expect { options.call(:status)[:required] = nil }.to raise_error(FrozenError)
    expect { options.call(:status).dig(:inclusion, :in) << "published" }.to raise_error(FrozenError)
    expect { options.call(:_self).delete(:required) }.to raise_error(FrozenError)
    expect(options.call(:status)).to include(inclusion: { in: %w[draft], message: nil })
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

  describe "about versions" do
    def define_treaty_with(default: false, &declaration)
      define_treaty do
        version("1.0", default:) do
          instance_eval(&declaration) if declaration
          response 204
          delegate_to ->(**) { {} }
        end
      end
    end

    def info_of(treaty)
      treaty.info.versions.first
    end

    it "asks lambdas at the moment of the call", :aggregate_failures do
      moment = false
      treaty = define_treaty_with(default: -> { moment }) { deprecated { moment } }

      expect(info_of(treaty)).to include(default: false, deprecated: false)
      moment = true
      expect(info_of(treaty)).to include(default: true, deprecated: true)
    end

    { "1.0" => true, nil => false }.each do |returned, shown|
      it "shows #{shown} if the block of deprecated returns #{returned.inspect}" do
        expect(info_of(define_treaty_with { deprecated { returned } })).to include(deprecated: shown)
      end
    end

    it "shows the number as it is written" do
      expect(info_of(define_treaty_with)).to include(version: "1.0", segments: [1, 0])
    end

    it "shows no attributes for a request that is not declared and for a response without a block" do
      expect(info_of(define_treaty_with)).to include(
        request: { attributes: {} }, response: { status: 204, attributes: {} }
      )
    end

    {
      "default" => ->(failure) { { default: failure } },
      "deprecated" => ->(failure) { { default: true, declaration: proc { deprecated(failure) } } }
    }.each do |option, arguments|
      it "raises the same error as a request if the lambda of #{option} fails", :aggregate_failures do
        arguments.call(-> { raise "No connection" }) => { default:, **rest }
        treaty = define_treaty_with(default:, &rest[:declaration])

        [-> { treaty.info }, -> { treaty.call!(version: nil, params: {}) }].each do |call|
          expect(&call).to raise_with_status(
            Treaty::Exceptions::Execution, 500, "Option '#{option}' of version 1.0 raised RuntimeError (No connection)"
          ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
        end
      end
    end

    it "raises a rejection if the exception of the lambda has a status in Rails" do
      treaty = define_treaty_with { deprecated { raise ActiveRecord::RecordNotFound, "No settings" } }

      expect { treaty.info }
        .to raise_with_status(Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found")
        .caused_by(ActiveRecord::RecordNotFound, "No settings")
    end
  end
end
