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

      it "works inside of an object, a group and an array" do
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
              message: "Conditional evaluation failed for attribute 'post.title'",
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
end
