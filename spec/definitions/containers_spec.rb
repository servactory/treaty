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

    it "does not help a group" do
      expect { build_contract(request: proc { object :_self, type: Hash }) }.to be_wrong(group_text("_self"))
    end
  end

  describe "of a type that takes no block" do
    TypeCatalog.scalar_types.each do |type|
      it "is an error for #{type}", :aggregate_failures do
        text = "of type '#{type}' cannot have a block. Blocks are only supported for: object, array"

        expect { build_contract(request: proc { attribute(:field, type) { string :title } }) }
          .to be_wrong("Attribute 'field' #{text}")
        expect { define_entity { array(:rows) { attribute(:_self, type) { string :title } } } }
          .to be_wrong("Attribute 'rows[]' #{text}")
      end
    end

    it "names an unknown type rather than its block" do
      expect { build_contract(request: proc { attribute(:post, :objct) { string :title } }) }.to be_wrong(
        "Unknown type 'objct' for attribute 'post'. " \
        "Allowed types: integer, string, boolean, object, array, date, time, datetime"
      )
    end
  end

  describe "of an array with several elements" do
    {
      "two values" => proc do
        string :_self
        integer :_self
      end,
      "the same value twice" => proc do
        string :_self
        string :_self
      end,
      "two objects" => proc do
        object(:_self) { string :title }
        object(:_self) { string :slug }
      end,
      "a value and an attribute" => proc do
        string :_self
        string :title
      end,
      "an attribute and an object" => proc do
        string :title
        object(:_self) { string :slug }
      end,
      "an entity with a group and an attribute" => proc { use_entity MixedEntity }
    }.each do |title, block|
      it "is an error with #{title}", :aggregate_failures do
        stub_const("MixedEntity", Class.new(Treaty::Entity::Base) do
          object(:_self) { string :slug }
          string :title
        end)
        text = "must declare either one _self or named fields, not both"

        expect { build_contract(request: proc { array(:tags, &block) }) }.to be_wrong("Attribute 'tags' #{text}")
        expect { build_contract(response: proc { object(:post) { array(:tags, &block) } }) }
          .to be_wrong("Attribute 'post.tags' #{text}")
        expect { define_entity { array(:rows) { array(:_self, &block) } } }.to be_wrong("Attribute 'rows[]' #{text}")
      end
    end
  end

  describe "of a group with an option" do
    call = ->(**) { true }

    {
      { type: Hash } => "type",
      { in: [{ title: "Hello" }] } => "inclusion",
      { transform: ->(value:) { value } } => "transform",
      { computed: call } => "computed",
      { default: { title: "Hello" } } => "default",
      { as: :post } => "as",
      { as: :post, required: true, if: call, default: {} } => "as, default"
    }.each do |options, unsupported|
      it "is an error with #{options.keys.join(', ')}", :aggregate_failures do
        group = proc { object(:_self, **options) { string :title } }
        text = "#{unsupported}. Supported options: required, if, unless"

        expect { build_contract(request: group) }.to be_wrong("Unsupported options for '_self': #{text}")
        expect { build_contract(response: proc { object(:post, &group) }) }
          .to be_wrong("Unsupported options for 'post._self': #{text}")
        expect { define_entity(&group) }.to be_wrong("Unsupported options for '_self': #{text}")
      end
    end

    it "is an error with a message for required, which a group never uses", :aggregate_failures do
      text = "message. Known keys: is"

      [true, false].each do |required|
        group = proc { object(:_self, required: { is: required, message: "Own text" }) { string :title } }

        expect { build_contract(request: group) }
          .to be_wrong("Unknown keys in option 'required' for attribute '_self': #{text}")
        expect { build_contract(response: proc { object(:post, &group) }) }
          .to be_wrong("Unknown keys in option 'required' for attribute 'post._self': #{text}")
      end
    end

    it "is allowed with required and with conditions" do
      declaration = proc do
        object(:_self, :optional) { string :title }
        object(:_self, :required) { string :slug }
        object(:_self, required: true, if: ->(**) { true }) { string :note }
        object(:_self, unless: ->(**) { true }) { string :kind }
      end

      expect { build_contract(request: declaration, response: declaration) }.not_to raise_error
    end
  end

  describe "of an array whose element has an option" do
    call = ->(**) { true }

    { { as: :value } => "as", { if: call } => "if", { unless: call } => "unless" }.each do |options, unsupported|
      it "is an error with #{unsupported}", :aggregate_failures do
        text = "#{unsupported}. " \
               "Supported options: type, required, inclusion, format, transform, cast, computed, default"
        entity = define_entity("ValueEntity") { string :_self, **options }

        expect { build_contract(request: proc { array(:tags) { string :_self, **options } }) }
          .to be_wrong("Unsupported options for 'tags[]': #{text}")
        expect { build_contract(response: proc { array(:rows) { object(:_self, **options) { string :title } } }) }
          .to be_wrong("Unsupported options for 'rows[]': #{text}")
        expect { build_contract(request: proc { object(:post) { array(:rows) { use_entity entity } } }) }
          .to be_wrong("Unsupported options for 'post.rows[]': #{text}")
      end
    end
  end

  it "uses a message for required of an element of an array" do
    required = { is: true, message: "Own text" }
    contract = build_contract(request: proc { array(:rows) { object(:_self, required:) { string :title } } })

    expect(contract).to reject_request({ rows: [{}] }).with_message("Error in array 'rows' at index 0: Own text")
  end

  it "takes a scalar named :_self outside of an array for an attribute like any other" do
    declaration = proc { string :_self, as: :value, if: ->(**) { true } }

    expect(build_contract(request: declaration).request({ _self: "Hello" })).to eq(value: "Hello")
  end

  it "lets a scalar named :_self stand next to groups, in any order" do
    declaration = proc do
      object(:_self) { string :title }
      string :_self
      object(:_self) { string :slug }
    end
    data = { title: "Hello", _self: "me", slug: "hello" }

    expect(build_contract(request: declaration).request(data)).to eq(data)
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
