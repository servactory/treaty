# frozen_string_literal: true

RSpec.describe "The transform option" do # rubocop:disable RSpec/DescribeClass
  strip = ->(value:) { value.strip }

  { "transform: lambda" => strip, "transform: { is: lambda }" => { is: strip } }.each do |form, transform|
    describe form do
      it_behaves_like "an option on every level", :string, { transform: },
                      passes: { " Hello " => "Hello" }
      it_behaves_like "an option on every level", :string, { transform: },
                      passes: { " Hello " => "Hello" }, entity: true
    end
  end

  describe "with null" do
    it_behaves_like "an option on every level", :string, { transform: ->(**) { "called" }, required: false },
                    passes: { nil => nil }
  end

  describe "with a lambda that returns another type" do
    it_behaves_like "an option on every level", :string, { transform: ->(value:) { value.split(",") } },
                    passes: { "ruby,rails" => %w[ruby rails] }
  end

  describe "with a lambda that returns nil" do
    it_behaves_like "an option on every level", :string, { transform: ->(**) {}, required: false },
                    passes: { "Hello" => nil }
  end

  describe "with a lambda that returns a model in a response" do
    let(:user) do
      stub_const("User", Class.new do
        include ActiveModel::Model
        include ActiveModel::Attributes
        include ActiveModel::Serializers::JSON

        attribute :name, :string
        attribute :password, :string

        def serializable_hash(_options = nil)
          { "name" => name }
        end
      end).new(name: "Ann", password: "secret")
    end

    it "gives the client the JSON of the model" do
      users = { "1" => user }
      contract = build_contract(response: proc { string :author, transform: ->(value:) { users.fetch(value) } })

      expect(JSON.parse(contract.respond({ author: "1" }).to_json)).to eq("author" => { "name" => "Ann" })
    end
  end

  describe "with a lambda that raises and a message" do
    it_behaves_like "an option on every level", :string,
                    { transform: { is: ->(**) { raise "Out of stock" }, message: "Choose another product" } },
                    rejects: ["Hello"], message: "Choose another product", sides: %i[request]

    {
      "an error" => RuntimeError.new("Out of stock"),
      "an error that has a status in Rails" => ActiveRecord::RecordNotFound.new("Couldn't find Product")
    }.each do |title, error|
      {
        "a text" => "Choose another product",
        "a lambda" => ->(attribute:, **) { "Choose another #{attribute}" }
      }.each do |form, message|
        it "rejects the request with #{form} and keeps #{title} as the cause", :aggregate_failures do
          contract = build_contract(
            request: proc { string :product, transform: { is: ->(**) { raise error }, message: } }
          )

          expect { contract.request({ product: "1" }) }.to raise_error(
            an_instance_of(Treaty::Exceptions::Validation)
              .and(having_attributes(message: "Choose another product", cause: equal(error)))
          )
          expect(contract).not_to be_called
        end
      end
    end
  end

  describe "of an attribute with a block" do
    it "gets the value after its attributes have been processed" do
      contract = build_contract(
        request: proc do
          object(:range, transform: ->(value:) { value.values }) { string :from, cast: :integer, as: :start }
          array(:ids, transform: ->(value:) { value.sum }) { string :_self, cast: :integer }
        end
      )

      expect(contract.request({ range: { from: "1", to: "2" }, ids: %w[1 2] })).to eq(range: [1], ids: 3)
    end
  end
end
