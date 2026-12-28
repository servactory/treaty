# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Conditionals::Base do
  subject(:conditional) do
    described_class.new(
      attribute_name: :test_attribute,
      attribute_path: "test_attribute",
      attribute_type: :string,
      option_schema:
    )
  end

  let(:option_schema) { ->(post:) { post[:published_at].present? } }

  describe "#validate_value!" do
    context "when called with any value" do
      it "accepts nil" do
        expect { conditional.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "accepts a string" do
        expect { conditional.validate_value!("test", build_scope) }.not_to raise_error
      end

      it "accepts an integer" do
        expect { conditional.validate_value!(123, build_scope) }.not_to raise_error
      end

      it "accepts a hash" do
        expect { conditional.validate_value!({ key: "value" }, build_scope) }.not_to raise_error
      end

      it "accepts an array" do
        expect { conditional.validate_value!([1, 2, 3], build_scope) }.not_to raise_error
      end

      it "accepts a boolean" do
        expect { conditional.validate_value!(true, build_scope) }.not_to raise_error
      end
    end
  end

  describe "#transform_value" do
    context "when called with any value" do
      it "returns nil unchanged" do
        result = conditional.transform_value(nil, build_scope)
        expect(result).to be_nil
      end

      it "returns string unchanged" do
        result = conditional.transform_value("test", build_scope)
        expect(result).to eq("test")
      end

      it "returns integer unchanged" do
        result = conditional.transform_value(123, build_scope)
        expect(result).to eq(123)
      end

      it "returns hash unchanged" do
        hash = { key: "value" }
        result = conditional.transform_value(hash, build_scope)
        expect(result).to eq(hash)
      end

      it "returns array unchanged" do
        array = [1, 2, 3]
        result = conditional.transform_value(array, build_scope)
        expect(result).to eq(array)
      end

      it "returns boolean unchanged" do
        result = conditional.transform_value(true, build_scope)
        expect(result).to be(true)
      end

      it "returns same object reference" do
        object = { complex: { nested: "data" } }
        result = conditional.transform_value(object, build_scope)
        expect(result).to be(object)
      end
    end
  end

  describe "in a contract" do
    { if: ->(note:) { note == "Note" }, unless: ->(note:) { note != "Note" } }.each do |option, condition|
      describe option.to_s do
        let(:declaration) do
          proc do
            string :note, :optional
            string :title, :required, option => condition
          end
        end

        it "requires an attribute if the condition is met" do
          expect(build_contract(request: declaration)).to reject_request({ note: "Note" }).naming(:title)
        end

        it "neither requires nor passes an attribute if the condition is not met", :aggregate_failures do
          contract = build_contract(request: declaration, response: declaration)

          expect(contract.request({ note: "Other" })).to eq(note: "Other")
          expect(contract.respond({ note: "Other", title: 1 })).to eq(note: "Other")
        end
      end
    end

    it_behaves_like "an option on every level", :string, { if: ->(**sent) { sent.to_s.include?("Hello") } },
                    passes: { "Hello" => "Hello", "Bye" => LevelCatalog::ABSENT }, levels: LevelCatalog.names - [:self]
  end

  it "sees the root and every object around, and the nearest one wins" do
    seen = []
    contract = build_contract(
      request: proc do
        string :kind
        object :post do
          object :author do
            object :post do
              string :title, if: ->(**attributes) { seen << attributes }
            end
          end
        end
      end
    )
    inner = { title: "Hello" }
    author = { post: inner }

    contract.request({ kind: "note", post: { author: } })

    expect(seen).to eq([{ kind: "note", post: inner, author: }])
  end

  it "is asked once for an attribute, once for a group and once for every element of an array" do
    calls = Hash.new(0)
    ask = ->(name) { ->(**) { calls[name] += 1 } }
    contract = build_contract(
      request: proc do
        string :title, if: ask.call(:attribute)
        object(:_self, if: ask.call(:group)) do
          string :kind
          integer :page
        end
        array(:rows) { string :code, if: ask.call(:element) }
      end
    )

    contract.request({ title: "Hello", kind: "note", page: 1, rows: [{ code: "1" }, { code: "2" }] })

    expect(calls).to eq(attribute: 1, group: 1, element: 2)
  end

  it "is asked twice about one object that stands in two places" do
    author = { name: "Ann" }
    contract = build_contract(
      response: proc do
        array :posts do
          boolean :signed
          object(:author) { string :name, if: ->(posts:) { posts[:signed] } }
        end
      end
    )

    expect(contract.respond({ posts: [{ signed: true, author: }, { signed: false, author: }] }))
      .to eq(posts: [{ signed: true, author: { name: "Ann" } }, { signed: false, author: {} }])
  end

  describe "of a group" do
    let(:contract) do
      build_contract(
        request: proc do
          string :note
          object :_self, if: ->(note:) { note == "Hello" } do
            string :title, :required
            integer :page, :optional
          end
        end
      )
    end

    it "requires and passes its attributes if it is met", :aggregate_failures do
      expect(contract).to reject_request({ note: "Hello" }).naming(:title)
      expect(contract.request({ note: "Hello", title: "Title", page: 1 }))
        .to eq(note: "Hello", title: "Title", page: 1)
    end

    it "neither requires, nor checks, nor passes them if it is not met", :aggregate_failures do
      expect(contract.request({ note: "Bye" })).to eq(note: "Bye")
      expect(contract.request({ note: "Bye", title: "Title", page: "1" })).to eq(note: "Bye")
    end
  end

  it "leaves what is inside of an object unchecked if the object is left out" do
    contract = build_contract(
      request: proc do
        string :note
        object(:post, if: ->(note:) { note == "Hello" }) { integer :views }
      end
    )

    expect(contract.request({ note: "Bye", post: { views: "1" } })).to eq(note: "Bye")
  end

  describe "of two attributes with one result name" do
    let(:contract) do
      build_contract(
        request: proc do
          string :kind
          string :title, as: :name, if: ->(kind:) { kind != "login" }
          object(:_self, unless: ->(kind:) { kind == "title" }) { string :login, as: :name }
        end
      )
    end

    it "gives the value of the one whose condition is met" do
      expect(contract.request({ kind: "login", login: "ann", title: "Hello" })).to eq(kind: "login", name: "ann")
    end

    it "is an error if both conditions are met" do
      expect { contract.request({ kind: "both", title: "Hello", login: "ann" }) }.to raise_definition(
        "TestTreaty, version 1: Attributes 'title' and 'login' have the same result name 'name', " \
        "and the conditions of both are met"
      )
    end
  end
end
