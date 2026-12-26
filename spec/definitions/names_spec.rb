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

  describe "unknown method" do
    # Ruby 3.3 opens the quote with a backtick.
    def be_unknown(name, receiver)
      raise_error(NoMethodError, /\Aundefined method [`']#{name}' for #{receiver}\z/)
    end

    side = "an instance of Treaty::Action"

    {
      "in the root of a request" =>
        ["#{side}::Request::Factory", ->(spec, block) { spec.build_contract(request: block) }],
      "in the root of a response" =>
        ["#{side}::Response::Factory", ->(spec, block) { spec.build_contract(response: block) }],
      "in the root of an entity" =>
        ["class PostEntity", ->(spec, block) { spec.define_entity("PostEntity", &block) }],
      "in an object" =>
        ["an instance of Treaty::Entity::Attribute::Builder",
         ->(spec, block) { spec.build_contract(request: proc { object(:post, &block) }) }]
    }.each do |place, (receiver, declare)|
      it "is an error of Ruby with a suggestion #{place}", :aggregate_failures do
        expect { declare.call(self, proc { strng :title }) }.to be_unknown("strng", receiver) { |error|
          expect(error.detailed_message(highlight: false)).to include("Did you mean?  string")
        }
      end
    end

    { "find" => [1], "call" => [{ params: {} }], "where" => [:title] }.each do |name, arguments|
      it "#{name} does not declare an attribute of an entity", :aggregate_failures do
        entity = define_entity("PostEntity") { string :title }

        expect { entity.public_send(name, *arguments) }.to be_unknown(name, "class PostEntity")
        expect(entity.info.attributes.keys).to eq(%i[title])
      end
    end

    it "has no answer in respond_to?" do
      entity = define_entity("PostEntity") { string :title }

      expect([entity.respond_to?(:string), entity.respond_to?(:strng)]).to eq([true, false])
    end
  end
end
