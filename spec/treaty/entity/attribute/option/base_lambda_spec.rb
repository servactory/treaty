# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Base do
  describe "a lambda" do
    it "can be an object that responds to call" do
      build = ->(&body) { Object.new.tap { |object| object.define_singleton_method(:call, &body) } }
      contract = build_contract(
        request: proc do
          string :title, transform: build.call { |value:| value.upcase }
          string :slug, computed: build.call { |title:| title.downcase }
          string :shown, if: build.call { true }
          string :kept, unless: build.call { false }
        end
      )

      expect(contract.request({ title: "Hello", shown: "a", kept: "b" }))
        .to eq(title: "HELLO", slug: "hello", shown: "a", kept: "b")
    end

    describe "in an element of an array" do
      %i[computed if].each do |option|
        it "gets the root that is collected once for all elements, #{option}" do
          callable = ->(**attributes) { attributes.key?(:note) }
          entity = define_entity do
            object(:post) { array(:rows) { string :title, :optional, option => callable } }
          end
          version = instance_double(Treaty::Action::Versions::Factory, request_factory: entity)
          params = { post: { rows: [{ title: "First" }, { title: "Second" }] } }
          request = Treaty::Action::Request::Validator.new(params:, version_factory: version)
          allow(request).to receive(:visible).and_call_original

          request.validate!

          expect(request).to have_received(:visible).once
        end
      end

      it "gets the root with the element under the name of the array, an undeclared field too" do
        seen = []
        rows = [{ title: "First" }, { title: "Second" }]
        contract = build_contract(
          request: proc do
            array(:rows) do
              string :title
              string :by_rest, :optional, if: ->(**attributes) { seen.push(attributes) }
              string :all, computed: ->(**attributes) { attributes.inspect }
            end
          end
        )
        all = contract.request({ extra: 1, rows: })[:rows].pluck(:all)

        expect([seen, all])
          .to eq([rows.map { |row| { extra: 1, rows: row } }, [{ extra: 1, rows: }.inspect] * 2])
      end

      it "gets an element that is declared by object :_self only under the name of the array" do
        contract = build_contract(
          request: proc do
            array :rows do
              object :_self do
                string :kind
                string :title, if: ->(rows:, **others) { others.empty? && rows[:kind] == "a" }
              end
            end
          end
        )

        expect(contract.request({ rows: [{ kind: "a", title: "Hello" }, { kind: "b", title: "Bye" }] }))
          .to eq(rows: [{ kind: "a", title: "Hello" }, { kind: "b" }])
      end

      it "cannot change the root for the others" do
        clear = lambda do |attributes|
          attributes.clear
          true
        end
        contract = build_contract(
          request: proc do
            string :first, if: clear
            array(:rows) { string :title, if: clear }
            string :last, computed: clear
            string :all, computed: ->(**attributes) { attributes.keys.inspect }
          end
        )
        sent = { first: "a", rows: [{ title: "Hello" }, { title: "Bye" }] }

        expect(contract.request(sent)).to eq(**sent, last: true, all: "[:first, :rows]")
      end
    end

    it "gets the root under symbols from params of a controller, and a nested value as it came" do
      params = ActionController::Parameters.new({ post: { title: "Hello" }, admin: true })
      contract = build_contract(
        request: proc do
          object(:post) { string :title, if: ->(post:) { post["title"] == "Hello" } }
          string :names, computed: ->(**attributes) { attributes.keys.inspect }
        end
      )

      expect(contract.request(params)).to eq(post: { title: "Hello" }, names: "[:post, :admin]")
    end

    describe "that names a field nobody sent" do
      it "gets nil, its own value for an optional argument, and no key among the rest" do
        seen = []
        contract = build_contract(
          request: proc do
            integer :flag, :optional
            string :title, if: ->(flag: 1) { seen.push(flag) }
            object(:post) { string :kind, if: ->(flag:) { seen.push(flag) } }
            string :note, if: ->(**rest) { seen.push(rest) }
          end
        )
        sent = { title: "Hello", post: { kind: "a" }, note: "b" }

        expect([contract.request(sent), seen]).to eq([sent, [1, nil, sent]])
      end

      it "is an error of Ruby if the field is not declared either" do
        contract = build_contract(request: proc { string :title, computed: ->(flag:) { flag } })

        expect { contract.request({}) }.to raise_with_status(
          Treaty::Exceptions::Execution,
          500,
          "Computed failed for attribute 'title'. ArgumentError (missing keyword: :flag)"
        ).caused_by(ArgumentError, "missing keyword: :flag").raised_in(__FILE__)
      end
    end
  end
end
