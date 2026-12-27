# frozen_string_literal: true

RSpec.describe "The if and unless options" do # rubocop:disable RSpec/DescribeClass
  { if: ->(note:) { note == "Note" }, unless: ->(note:) { note != "Note" } }.each do |option, met_in_root|
    describe option.to_s do
      let(:required) { proc { string(:title, :required, option => met_in_root) } }
      let(:declaration) do
        title = required
        proc do
          string :note, :optional
          instance_eval(&title)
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

      it "works inside of a group and an array" do
        condition = option == :if ? ->(rows:) { rows[:kind] == "a" } : ->(rows:) { rows[:kind] != "a" }
        contract = build_contract(
          request: proc do
            object(:_self) { string(:title, :required, option => met_in_root) }
            string :note
            array :rows do
              string :kind
              string :code, :required, option => condition
            end
          end
        )

        expect(contract.request({ note: "Other", rows: [{ kind: "a", code: "1" }, { kind: "b", code: "2" }] }))
          .to eq(note: "Other", rows: [{ kind: "a", code: "1" }, { kind: "b" }])
      end

      it "raises Execution if the lambda fails, and keeps the error as the cause", :aggregate_failures do
        contract = build_contract(
          request: proc { object(:post) { string :title, option => ->(post:) { post.fetch(:kind) } } }
        )

        expect { contract.request({ post: { title: "Hello" } }) }.to raise_error(
          an_instance_of(Treaty::Exceptions::Execution).and(
            having_attributes(
              message: be_message_with_place(
                "Conditional evaluation failed for attribute 'post.title'. KeyError (key not found: :kind)", __FILE__
              ),
              cause: an_instance_of(KeyError)
            )
          )
        )
        expect(contract).not_to be_called
      end
    end
  end

  it "see the root and every object around, and the nearest one wins" do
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

  it "run the lambda once for a place, and one object in two places is asked twice", :aggregate_failures do
    calls = []
    author = { name: "Ann" }
    contract = build_contract(
      response: proc do
        array :posts do
          boolean :signed
          object :author do
            string :name, if: ->(posts:) { calls.push(posts[:signed]).last }
          end
        end
      end
    )

    expect(contract.respond({ posts: [{ signed: true, author: }, { signed: false, author: }] }))
      .to eq(posts: [{ signed: true, author: { name: "Ann" } }, { signed: false, author: {} }])
    expect(calls).to eq([true, false])
  end

  describe "two attributes with one result name" do
    let(:declaration) do
      proc do
        string :kind
        string :title, as: :name, if: ->(kind:) { kind != "login" }
        object(:_self, unless: ->(kind:) { kind == "title" }) { string :login, as: :name }
      end
    end

    it "give the value of the one whose condition is met" do
      expect(build_contract(request: declaration).request({ kind: "login", login: "ann", title: "Hello" }))
        .to eq(kind: "login", name: "ann")
    end

    it "raise Definition if both conditions are met" do
      contract = build_contract(request: declaration)

      expect { contract.request({ kind: "both", title: "Hello", login: "ann" }) }.to raise_error(
        Treaty::Exceptions::Definition,
        "TestTreaty, version 1: Attributes 'title' and 'login' have the same result name 'name', " \
        "and the conditions of both are met"
      )
    end
  end

  shared_examples "a condition" do |option, side|
    let(:met) do
      {
        if: ->(**sent) { sent.to_s.include?("Hello") },
        unless: ->(**sent) { !sent.to_s.include?("Hello") }
      }.fetch(option)
    end

    def results_of(contract, side)
      %w[Hello Bye].map { |value| contract.through(side, level.wrap(value)) }
    end

    LevelCatalog.names.without(:self).each do |name|
      describe "of an attribute in #{LevelCatalog.fetch(name).title}" do
        let(:level) { LevelCatalog.fetch(name) }

        it "decides whether it is there" do
          contract = build_contract(side => level.declare(:string, option => met))

          expect(results_of(contract, side)).to eq([level.wrap("Hello"), level.wrap(LevelCatalog::ABSENT)])
        end

        it "decides whether it is there, written as { is: lambda }" do
          contract = build_contract(side => level.declare(:string, option => { is: met }))

          expect(results_of(contract, side)).to eq([level.wrap("Hello"), level.wrap(LevelCatalog::ABSENT)])
        end

        it "decides whether it is there, declared in an entity" do
          contract = build_contract(side => define_entity(&level.declare(:string, option => met)))

          expect(results_of(contract, side)).to eq([level.wrap("Hello"), level.wrap(LevelCatalog::ABSENT)])
        end
      end
    end

    it "decides whether an object with a block is there" do
      condition = met
      contract = build_contract(side => proc { object(:post, option => condition) { string :title } })

      expect(%w[Hello Bye].map { |title| contract.through(side, { post: { title: } }) })
        .to eq([{ post: { title: "Hello" } }, {}])
    end

    it "decides whether an array with a block is there" do
      condition = met
      contract = build_contract(side => proc { array(:tags, option => condition) { string :_self } })

      expect(%w[Hello Bye].map { |tag| contract.through(side, { tags: [tag] }) }).to eq([{ tags: ["Hello"] }, {}])
    end

    it "takes any value but nil and false for true" do
      results = [true, 0, "", nil, false].map do |returned|
        contract = build_contract(
          side => proc do
            string :note
            string :title, option => ->(**) { returned }
          end
        )
        contract.through(side, { note: "Note", title: "Hello" }).key?(:title)
      end

      expect(results).to eq(option == :if ? [true, true, true, false, false] : [false, false, false, true, true])
    end

    it "gets an attribute of the root and an object around by their names" do
      condition = { if: ->(kind:, post:) { kind == post[:kind] }, unless: ->(kind:, post:) { kind != post[:kind] } }
      contract = build_contract(
        side => proc do
          string :kind
          object :post do
            string :kind
            string :title, option => condition.fetch(option)
          end
        end
      )

      expect(%w[a b].map { |kind| contract.through(side, { kind: "a", post: { kind:, title: "Hello" } }) })
        .to eq([{ kind: "a", post: { kind: "a", title: "Hello" } }, { kind: "a", post: { kind: "b" } }])
    end

    it "gets the nearest of two objects with one name" do
      condition = { if: ->(post:) { post[:kind] == "a" }, unless: ->(post:) { post[:kind] != "a" } }
      contract = build_contract(
        side => proc do
          object :post do
            string :kind
            object :post do
              string :kind
              string :title, option => condition.fetch(option)
            end
          end
        end
      )
      data = { post: { kind: "b", post: { kind: "a", title: "Hello" } } }

      expect(contract.through(side, data)).to eq(data)
    end

    it "does not check what is inside of an object that is left out" do
      condition = { if: ->(note:) { note == "Hello" }, unless: ->(note:) { note != "Hello" } }
      contract = build_contract(
        side => proc do
          string :note
          object(:post, option => condition.fetch(option)) { integer :views }
        end
      )

      expect(contract.through(side, { note: "Bye", post: { views: "1" } })).to eq(note: "Bye")
    end

    it "decides about a whole group in the root and in an object" do
      condition = met
      fields = proc do
        string :note
        object :_self, option => condition do
          string :title, :required
          integer :page
        end
      end
      contract = build_contract(
        side => proc do
          instance_eval(&fields)
          object(:post, &fields)
        end
      )
      whole = { note: "Hello", title: "Title", page: 1 }

      expect(%w[Hello Bye].map { |note| contract.through(side, { **whole, note:, post: { **whole, note: } }) })
        .to eq([{ **whole, post: whole }, { note: "Bye", post: { note: "Bye" } }])
    end

    it "sees what is not in the result: an undeclared field, a value for computed, attributes with conditions" do
      seen = []
      fields = proc do
        string :total, :optional, computed: ->(**) { "computed" }
        string :shown, if: ->(**) { true }
        string :hidden, if: ->(**) { false }
      end
      contract = build_contract(
        side => proc do
          string :title, option => ->(**attributes) { seen.push(attributes) && option == :if }
          instance_eval(&fields)
          object(:post, &fields)
        end
      )
      sent = { total: "sent", shown: "a", hidden: "b", extra: "c" }
      data = { title: "Hello", **sent, post: sent }
      received = { total: "computed", shown: "a" }

      expect([contract.through(side, data), seen]).to eq([{ title: "Hello", **received, post: received }, [data]])
    end

    it "takes a lambda with one positional argument and an object that responds to call" do
      seen = []
      answer = ->(input) { seen.push(input) && option == :if }
      callable = Object.new.tap { |object| object.define_singleton_method(:call) { |input| answer.call(input) } }
      contract = build_contract(
        side => proc do
          string :title, option => answer
          string :kind, option => callable
        end
      )

      expect([contract.through(side, { title: "Hello", kind: "note", extra: 1 }), seen])
        .to eq([{ title: "Hello", kind: "note" }, [{ title: "Hello", kind: "note", extra: 1 }] * 2])
    end

    it "is asked once for an attribute, once for a group and once for every element of an array" do
      calls = Hash.new(0)
      ask = ->(name) { ->(**) { calls[name] += 1 } }
      ask = ->(name) { ->(**) { (calls[name] += 1).zero? } } if option == :unless
      contract = build_contract(
        side => proc do
          string :title, option => ask.call(:attribute)
          object(:_self, option => ask.call(:group)) do
            string :kind
            integer :page
          end
          array(:rows) { string :code, option => ask.call(:element) }
        end
      )

      contract.through(side, { title: "Hello", kind: "note", page: 1, rows: [{ code: "1" }, { code: "2" }] })

      expect(calls).to eq(attribute: 1, group: 1, element: 2)
    end

    it "gets an element that is declared by object :_self only under the name of the array" do
      condition = {
        if: ->(rows:, **others) { others.empty? && rows[:kind] == "a" },
        unless: ->(rows:, **others) { others.any? || rows[:kind] != "a" }
      }
      contract = build_contract(
        side => proc do
          array :rows do
            object :_self do
              string :kind
              string :title, option => condition.fetch(option)
            end
          end
        end
      )

      expect(contract.through(side, { rows: [{ kind: "a", title: "Hello" }, { kind: "b", title: "Bye" }] }))
        .to eq(rows: [{ kind: "a", title: "Hello" }, { kind: "b" }])
    end
  end

  %i[if unless].product(%i[request response]).each do |option, side|
    describe "#{option} in a #{side}" do
      it_behaves_like "a condition", option, side
    end
  end

  {
    if: [->(post:) { post[:status] == "draft" }, ->(post:) { post["status"] == "draft" }],
    unless: [->(post:) { post[:status] != "draft" }, ->(post:) { post["status"] != "draft" }]
  }.each do |option, (by_symbol, by_string)|
    describe "#{option} that reads a nested value" do
      let(:data) { { "post" => { "status" => "draft", "title" => "Hello" } } }

      it "finds it by a symbol in params of a controller" do
        contract = build_contract(request: proc { object(:post) { string :title, option => by_symbol } })

        expect(contract.request(ActionController::Parameters.new(data))).to eq(post: { title: "Hello" })
      end

      it "finds it by a string in a hash with string keys" do
        contract = build_contract(request: proc { object(:post) { string :title, option => by_string } })

        expect(contract.request(data)).to eq(post: { title: "Hello" })
      end
    end
  end
end
