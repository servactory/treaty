# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Collection do
  describe ":_self as a group of attributes" do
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

    it "leaves them in the object in which it is" do
      declaration = proc do
        object :post do
          string :title
          object(:_self) { integer :views, cast: :string }
        end
      end
      data = { post: { title: "Hello", views: 1, extra: 2 } }

      results = [build_contract(request: declaration).request(data),
                 build_contract(response: declaration).respond(data)]

      expect(results).to all(eq(post: { title: "Hello", views: "1" }))
    end

    it "passes nothing if all its attributes are optional and nothing was sent" do
      contract = build_contract(request: proc { object(:_self) { integer :page, :optional } })

      expect(contract.request({})).to eq({})
    end

    describe "in two optional groups with one entity" do
      let(:contract) do
        entity = define_entity("AuthorEntity") do
          string :name, default: -> {}
          string :email, :optional
        end

        build_contract(
          request: proc do
            string :kind, :optional
            object(:_self, :optional, if: ->(kind:) { kind == "a" }) { use_entity entity }
            object(:_self, :optional, if: ->(kind:) { kind != "a" }) { use_entity entity }
          end
        )
      end

      it "requires the attribute if another one of the group was sent" do
        expect(contract).to reject_request({ kind: "a", email: "ann@example.com" })
          .with_message("Attribute 'name' is required but was not provided or is empty")
      end

      it "does not require it if nothing of the group was sent" do
        expect(contract.request({ kind: "a" })).to eq(kind: "a", name: nil)
      end
    end

    it "requires an attribute of a required group although an empty optional one with it is left out" do
      entity = define_entity("AuthorEntity") { string :name, default: -> {} }
      contract = build_contract(
        request: proc do
          string :kind
          object(:_self, :optional, if: ->(kind:) { kind == "a" }) { use_entity entity }
          object(:_self, if: ->(kind:) { kind != "a" }) { use_entity entity }
        end
      )

      expect(contract).to reject_request({ kind: "b" })
        .with_message("Attribute 'name' is required but was not provided or is empty")
    end

    it "blames the missing attribute and not the group" do
      contract = build_contract(response: proc { object(:_self) { string :id, :required } })

      expect(contract).to reject_response({}).naming(:id)
    end
  end

  describe ":_self as an element of an array" do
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

  describe ":_self as a group without a value of its own" do
    it "is not blamed for a missing attribute" do
      contract = build_contract(request: proc { object(:_self) { string :signature } })

      expect(contract).to reject_request({})
        .with_message("Attribute 'signature' is required but was not provided or is empty")
    end

    describe "if it is optional" do
      let(:declaration) do
        proc do
          object :_self, :optional do
            string :signature, :required
            integer :page, default: 1
            string :kind, computed: ->(**) { "note" }
          end
        end
      end

      it "does not require anything if nothing was sent, but fills in what does not come from outside" do
        expect(build_contract(request: declaration).request({})).to eq(page: 1, kind: "note")
      end

      it "does the same in a response" do
        expect(build_contract(response: declaration).respond({})).to eq(signature: nil, page: 1, kind: "note")
      end

      it "requires its attributes if one of them was sent" do
        expect(build_contract(request: declaration)).to reject_request({ page: 2 }).naming(:signature)
      end
    end

    { "nil" => nil, "a lambda that returns nil" => -> {} }.each do |title, default|
      describe "if it is optional and the default of a required attribute is #{title}" do
        let(:declaration) do
          proc do
            object :_self, :optional do
              string(:note, :required, default:)
              string :kind, :optional
            end
          end
        end
        let(:text) { "Attribute 'note' is required but was not provided or is empty" }

        it "fills in nil if nothing was sent" do
          expect(build_contract(request: declaration).request({})).to eq(note: nil)
        end

        it "fills in nil in a response" do
          expect(build_contract(response: declaration).respond({})).to eq(note: nil, kind: nil)
        end

        it "fills in nil for an attribute of a group inside of it" do
          contract = build_contract(
            request: proc { object(:_self, :optional) { object(:_self) { string(:note, :required, default:) } } }
          )

          expect(contract.request({})).to eq(note: nil)
        end

        it "requires the attribute if another one was sent" do
          expect { build_contract(request: declaration).request({ kind: "draft" }) }
            .to raise_with_status(Treaty::Exceptions::Validation, 422, text)
        end

        it "requires the attribute in a response if the service returned another one" do
          expect { build_contract(response: declaration).respond({ kind: "draft" }) }
            .to raise_with_status(Treaty::Exceptions::Execution, 500, "TestTreaty, version 1, response: #{text}")
        end
      end
    end

    it "is required in a response too unless the author made it optional" do
      contract = build_contract(response: proc { object(:_self) { string :signature, :required } })

      expect(contract).to reject_response({}).naming(:signature)
    end
  end

  describe ":_self as an object in an array" do
    it "has its options applied and passes only declared attributes" do
      contract = build_contract(
        request: proc do
          array :rows do
            object :_self do
              string :title, as: :name, transform: ->(value:) { value.strip }
              string :kind, default: "note"
            end
          end
        end
      )

      expect(contract.request({ rows: [{ title: " Hello ", admin: true }] }))
        .to eq(rows: [{ name: "Hello", kind: "note" }])
    end

    {
      "transform" => [{ transform: ->(value:) { value.keys } }, { title: "Hello", admin: true }, [:title]],
      "computed" => [
        { computed: ->(rows:) { { title: rows.size.to_s, admin: true } } }, { title: "Hello" }, { title: "2" }
      ],
      "default" => [{ default: { title: "Draft" } }, nil, { title: "Draft" }]
    }.each do |option, (options, sent, received)|
      it "takes #{option} for the whole element" do
        declaration = proc { array(:rows) { object(:_self, **options) { string :title } } }
        data = { rows: [sent, sent] }

        results = [build_contract(request: declaration).request(data),
                   build_contract(response: declaration).respond(data)]

        expect(results).to all(eq(rows: [received, received]))
      end
    end

    {
      "required" => [
        { required: true }, {}, "Attribute 'rows[1]' is required but was not provided or is empty"
      ],
      "type" => [{ type: Hash }, "Bye", "Attribute 'rows[1]' must be a Hash (object), got String"],
      "in" => [{ in: [{ title: "Hello" }] }, { title: "Bye" }, "Attribute 'rows[1]' must be one of: "]
    }.each do |option, (options, wrong, message)|
      it "checks the whole element by #{option}" do
        contract = build_contract(request: proc { array(:rows) { object(:_self, **options) { string :title } } })

        expect(contract).to reject_request({ rows: [{ title: "Hello" }, wrong] })
          .with_message(a_string_starting_with(message))
      end
    end
  end
end
