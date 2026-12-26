# frozen_string_literal: true

RSpec.describe "The computed option" do # rubocop:disable RSpec/DescribeClass
  detect = ->(**attributes) { attributes.to_s.include?("Hello") ? "greeting" : "other" }

  { "computed: lambda" => detect, "computed: { is: lambda }" => { is: detect } }.each do |form, computed|
    describe form do
      it_behaves_like "an option on every level", :string, { computed:, required: false },
                      passes: { "Hello" => "greeting", "Bye" => "other", nil => "other" }
      it_behaves_like "an option on every level", :string, { computed:, required: false },
                      passes: { "Hello" => "greeting", "Bye" => "other", nil => "other" }, entity: true
      it_behaves_like "an option on every level", :string, { computed:, required: false },
                      passes: { LevelCatalog::ABSENT => "other" }, levels: LevelCatalog.names - [:self]
    end
  end

  describe "with a lambda that returns another type" do
    it_behaves_like "an option on every level", :string, { computed: ->(**) { [1, 2] }, required: false },
                    passes: { "Hello" => [1, 2] }
  end

  describe "with a lambda that returns nil" do
    it_behaves_like "an option on every level", :string, { computed: ->(**) {}, required: false },
                    passes: { "Hello" => nil }
  end

  describe "in an array" do
    let(:sent) { { items: [{ price: 2 }, { price: 3 }] } }
    let(:declaration) do
      proc do
        array :items do
          integer :price
          integer :total, :optional, computed: ->(**attributes) { attributes[:items].sum { |item| item[:price] } }
        end
      end
    end

    it "sees the whole array in a request" do
      expect(build_contract(request: declaration).request(sent))
        .to eq(items: [{ price: 2, total: 5 }, { price: 3, total: 5 }])
    end

    it "sees the whole array in a response" do
      expect(build_contract(response: declaration).respond(sent))
        .to eq(items: [{ price: 2, total: 5 }, { price: 3, total: 5 }])
    end
  end

  describe "with an undeclared field and a value for the computed attribute" do
    let(:author) do
      stub_const("User", Class.new do
        include ActiveModel::Model

        attr_accessor :name
      end).new(name: "Ann")
    end
    let(:seen) { [] }
    let(:fields) do
      calls = seen
      proc do
        string :title
        string :summary, :optional, computed: ->(**attributes) { "computed #{calls.push(attributes).size}" }
      end
    end

    describe "in the root" do
      let(:sent) { { title: "Hello", summary: "sent", author: } }

      it "sees both in a request, and neither reaches the service", :aggregate_failures do
        expect(build_contract(request: fields).request(sent)).to eq(title: "Hello", summary: "computed 1")
        expect(seen).to eq([sent])
      end

      it "sees both in a response, and neither reaches the client", :aggregate_failures do
        expect(build_contract(response: fields).respond(sent)).to eq(title: "Hello", summary: "computed 1")
        expect(seen).to eq([sent])
      end
    end

    describe "in an object" do
      let(:sent) { { post: { title: "Hello", summary: "sent", author: } } }
      let(:declaration) do
        attributes = fields
        proc { object(:post, &attributes) }
      end

      it "sees both in a request, and neither reaches the service", :aggregate_failures do
        expect(build_contract(request: declaration).request(sent))
          .to eq(post: { title: "Hello", summary: "computed 1" })
        expect(seen).to eq([sent])
      end

      it "sees both in a response, and neither reaches the client", :aggregate_failures do
        expect(build_contract(response: declaration).respond(sent))
          .to eq(post: { title: "Hello", summary: "computed 1" })
        expect(seen).to eq([sent])
      end
    end
  end

  describe "with an attribute whose condition is false" do
    let(:sent) { { post: { title: "Hello", draft: "Text" } } }
    let(:declaration) do
      proc do
        object :post do
          string :title
          string :draft, if: ->(**) { false }
          string :summary, :optional, computed: ->(**attributes) { attributes[:post][:draft] }
        end
      end
    end

    it "sees its value in a request, and the attribute does not reach the service" do
      expect(build_contract(request: declaration).request(sent)).to eq(post: { title: "Hello", summary: "Text" })
    end

    it "sees its value in a response, and the attribute does not reach the client" do
      expect(build_contract(response: declaration).respond(sent)).to eq(post: { title: "Hello", summary: "Text" })
    end
  end

  describe "with a lambda that raises and a message" do
    it_behaves_like "an option on every level", :string,
                    { computed: { is: ->(**) { raise "No rate" }, message: "Try another currency" }, required: false },
                    rejects: ["Hello"], message: "Try another currency", sides: %i[request]

    {
      "an error" => RuntimeError.new("No rate"),
      "an error that has a status in Rails" => ActiveRecord::RecordNotFound.new("Couldn't find Rate")
    }.each do |title, error|
      {
        "a text" => "Try another currency",
        "a lambda" => ->(attribute:, **) { "Try another #{attribute}" }
      }.each do |form, message|
        it "rejects the request with #{form} and keeps #{title} as the cause", :aggregate_failures do
          contract = build_contract(
            request: proc { string :currency, :optional, computed: { is: ->(**) { raise error }, message: } }
          )

          expect { contract.request({ currency: "EUR" }) }.to raise_error(
            an_instance_of(Treaty::Exceptions::Validation)
              .and(having_attributes(message: "Try another currency", cause: equal(error)))
          )
          expect(contract).not_to be_called
        end
      end
    end
  end
end
