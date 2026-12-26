# frozen_string_literal: true

RSpec.describe "Declaration of blocks" do # rubocop:disable RSpec/DescribeClass
  # Every way to leave a block without attributes.
  without_attributes = {
    "without a block" => nil,
    "with an empty block" => proc {},
    "with an entity without attributes" => proc { use_entity EmptyEntity },
    "with an entity whose parent has no attributes either" => proc { use_entity EmptyChildEntity }
  }

  before do
    stub_const("EmptyEntity", Class.new(Treaty::Entity::Base))
    stub_const("EmptyChildEntity", Class.new(EmptyEntity))
  end

  def object_text(path, name = path)
    "Attribute '#{path}' has no fields. Declare them in a block, " \
      "or accept any hash with `object :#{name}, type: Hash`"
  end

  def array_text(path, name = path)
    "Attribute '#{path}' has no elements. Declare them in a block, " \
      "or accept any hashes with `array(:#{name}) { object :_self, type: Hash }`"
  end

  def group_text(path)
    "Group '#{path}' has no fields. Declare them in a block"
  end

  def be_wrong(text)
    raise_with_status(Treaty::Exceptions::Definition, 500, text)
  end

  {
    "a request" => ->(spec, side) { spec.build_contract(request: side) },
    "a response" => ->(spec, side) { spec.build_contract(response: side) },
    "an entity" => ->(spec, side) { spec.define_entity(&side) }
  }.each do |place, declare|
    describe "in #{place}" do
      without_attributes.each do |title, block|
        it "is an error for an object #{title}", :aggregate_failures do
          expect { declare.call(self, proc { object(:post, &block) }) }.to be_wrong(object_text("post"))
          expect { declare.call(self, proc { array(:posts) { object(:author, &block) } }) }
            .to be_wrong(object_text("posts[].author", "author"))
        end

        it "is an error for an array #{title}", :aggregate_failures do
          expect { declare.call(self, proc { array(:tags, &block) }) }.to be_wrong(array_text("tags"))
          expect { declare.call(self, proc { object(:post) { array(:tags, &block) } }) }
            .to be_wrong(array_text("post.tags", "tags"))
        end

        it "is an error for a group #{title}", :aggregate_failures do
          expect { declare.call(self, proc { object(:_self, &block) }) }.to be_wrong(group_text("_self"))
          expect { declare.call(self, proc { object(:post) { object(:_self, &block) } }) }
            .to be_wrong(group_text("post._self"))
        end

        it "is an error for an object as an element of an array #{title}" do
          expect { declare.call(self, proc { array(:rows) { object(:_self, &block) } }) }
            .to be_wrong(object_text("rows[]", "_self"))
        end
      end
    end
  end

  describe "the type option without a block" do
    before { stub_const("Account", Struct.new(:title)) }

    it "is an error if it names another class than Hash", :aggregate_failures do
      [Account, { is: Account }, Class.new(Hash), { message: "Own text" }].each do |type|
        expect { build_contract(response: proc { object :post, type: }) }.to be_wrong(object_text("post"))
      end
    end

    it "does not help an array or a group", :aggregate_failures do
      expect { build_contract(request: proc { array :rows, type: Hash }) }.to be_wrong(array_text("rows"))
      expect { build_contract(request: proc { object :_self, type: Hash }) }.to be_wrong(group_text("_self"))
    end
  end

  it "allows a request and a response without attributes" do
    contract = build_contract(request: proc {}, response: proc {})

    expect { contract.call }.to change(contract, :called?).from(false).to(true)
  end

  it "allows an entity without attributes as a request and a response" do
    expect(build_contract(request: EmptyEntity, response: EmptyChildEntity).call(params: { id: 1 }).data).to eq({})
  end

  it "takes the attributes of a parent for the attributes of an entity" do
    parent = define_entity("PostEntity") { string :title }
    child = stub_const("ChildEntity", Class.new(parent))
    contract = build_contract(request: proc { object(:post) { use_entity child } })

    expect(contract.request({ post: { title: "Hello", id: 1 } })).to eq(post: { title: "Hello" })
  end
end
