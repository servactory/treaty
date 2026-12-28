# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Base do
  types = "Allowed types: integer, string, boolean, object, array, date, time, datetime"
  castable = "integer, string, boolean, date, time, datetime"

  def be_unknown_option(option, path)
    raise_definition(
      "Unknown options for attribute '#{path}': #{option}. " \
      "Known options: type, required, inclusion, format, transform, cast, computed, default, as, if, unless"
    )
  end

  {
    "an unknown type" => [proc { attribute :title, :strng }, "Unknown type 'strng' for attribute 'title'. #{types}"],
    "in with an empty list" => [
      proc { string :status, in: [] },
      "Option 'inclusion' for attribute 'status' must have a non-empty array of allowed values"
    ],
    "in with a range" => [
      proc { integer :page, in: 1..10 },
      "Option 'inclusion' for attribute 'page' must have a non-empty array of allowed values"
    ],
    "in without a value of the type" => [
      proc { string :page, cast: :integer, in: [10, 20] },
      "Option 'inclusion' for attribute 'page' has no value of type 'string', so every value is rejected. " \
      "Allowed values: 10, 20"
    ],
    "in with elements in place of arrays" => [
      proc { array(:ids, in: [1, 2]) { integer :_self } },
      "Option 'inclusion' for attribute 'ids' has no value of type 'array', so every value is rejected. " \
      "Allowed values: 1, 2"
    ],
    "in with names in place of objects" => [
      proc { object(:post, in: %w[draft]) { string :title } },
      "Option 'inclusion' for attribute 'post' has no value of type 'object', so every value is rejected. " \
      "Allowed values: draft"
    ],
    "format of an attribute that is not a string" => [
      proc { integer :code, format: :email },
      "Option 'format' for attribute 'code' can only be used with String type. Current type: integer"
    ],
    "an unknown format" => [
      proc { string :email, format: :emial },
      "Unknown format 'emial' for attribute 'email'. " \
      "Allowed formats: uuid, email, password, duration, date, datetime, time, boolean"
    ],
    "as with a string" => [
      proc { string :title, as: "name" }, "Option 'as' for attribute 'title' must be a Symbol. Got: String"
    ],
    "cast of an array" => [
      proc { array(:tags, cast: :string) { string :_self } },
      "Option 'cast' for attribute 'tags' cannot be used with type 'array'. " \
      "Casting is only supported for: #{castable}"
    ],
    "cast to an unknown type" => [
      proc { string :price, cast: :money },
      "Option 'cast' for attribute 'price' cannot cast to 'money'. Supported target types: #{castable}"
    ],
    "cast that is not possible" => [
      proc { date :day, cast: :boolean },
      "Option 'cast' for attribute 'day' does not support conversion from 'date' to 'boolean'"
    ],
    "unknown helpers" => [
      proc { string :id, "required", :required, :optionl },
      "Unknown helpers for attribute 'id': \"required\", :optionl. Known helpers: :required, :optional"
    ],
    "the helpers required and optional" => [
      proc { string :title, :required, :optional }, "Attribute 'title' is declared both required and optional"
    ],
    "the helper optional next to the full form of required" => [
      proc { string :title, :optional, required: { is: true, message: "Own text" } },
      "Attribute 'title' is declared both required and optional"
    ],
    "in next to inclusion" => [
      proc { string :status, in: %w[draft], inclusion: %w[published] },
      "Options 'in' and 'inclusion' for attribute 'status' are one option. Keep one of them"
    ],
    "required without a value" => [
      proc { string :title, required: { message: "Own text" } },
      "Option 'required' for attribute 'title' is a hash without the key 'is'"
    ],
    "required with nil" => [
      proc { string :title, required: nil },
      "Option 'required' for attribute 'title' must be true or false. Got: NilClass"
    ],
    "a class for an array" => [
      proc { array(:rows, type: Hash) { string :title } },
      "Option 'type' for attribute 'rows' contradicts its declared type 'array'. Got: Hash"
    ],
    "the class of its own type" => [
      proc { string :title, type: String },
      "Option 'type' for attribute 'title' contradicts its declared type 'string'. Got: String"
    ],
    "the name of another type" => [
      proc { object(:post, type: :string) { string :title } },
      "Option 'type' for attribute 'post' contradicts its declared type 'object'. Got: :string"
    ]
  }.each do |title, (declaration, text)|
    it "with #{title} is an error" do
      expect { build_contract(request: declaration) }.to raise_definition(text)
    end
  end

  it "with unknown options is an error that names all of them" do
    expect { build_contract(request: proc { string :title, foo: 1, required: true, optional: true }) }
      .to be_unknown_option("foo, optional", "title")
  end

  %i[transform computed if unless].each do |option|
    it "with a string for #{option} is an error" do
      expect { build_contract(request: proc { string :title, option => "strip" }) }
        .to raise_definition("Option '#{option}' for attribute 'title' must be a Proc or Lambda. Got: String")
    end
  end

  describe "with an unknown key in the full form" do
    {
      in: [{ in: %w[draft], mesage: "Own text" }, "'inclusion' for attribute 'title': mesage. Known keys: in"],
      cast: [{ to: :integer, mesage: "Own text" }, "'cast' for attribute 'title': mesage. Known keys: to"],
      required: [
        { is: true, "message" => "Own text", foo: 1 },
        "'required' for attribute 'title': \"message\", foo. Known keys: is"
      ]
    }.each do |option, (value, text)|
      it "is an error in the option '#{option}'" do
        expect { build_contract(request: proc { string :title, option => value }) }
          .to raise_definition("Unknown keys in option #{text}, message")
      end
    end

    it "names an option that does not exist rather than its keys" do
      expect { build_contract(request: proc { string :title, requred: { is: true, mesage: "Own text" } }) }
        .to be_unknown_option("requred", "title")
    end
  end

  it "does not ask a model for its columns to show it" do
    stub_const("Account", Class.new { def self.inspect = raise("Asked the database") })

    expect { build_contract(request: proc { string :title, type: Account }) }.to raise_definition(
      "Option 'type' for attribute 'title' contradicts its declared type 'string'. Got: Account"
    )
  end

  describe "with options that agree with each other" do
    it "allows a helper next to the full form with the same value", :aggregate_failures do
      required = build_contract(request: proc { string :title, :required, required: { is: true, message: "Own text" } })
      optional = build_contract(request: proc { string :title, :optional, required: { is: false, message: "Unused" } })

      expect(required).to reject_request({}).with_message("Own text")
      expect(optional.request({ title: nil })).to eq(title: nil)
    end

    it "allows a list in which only some values have the type" do
      expect { build_contract(request: proc { string :page, in: [10, nil, "all"] }) }.not_to raise_error
    end

    it "allows a list of models for an object and of arrays for an array", :aggregate_failures do
      free = Struct.new(:name).new("free")
      contract = build_contract(
        response: proc do
          object(:plan, in: [free]) { string :name }
          array(:ids, in: [[1, 2]]) { integer :_self }
        end
      )

      expect(contract.respond({ plan: free, ids: [1, 2] })).to eq(plan: { name: "free" }, ids: [1, 2])
      expect(contract).to reject_response({ plan: free.dup.tap { _1.name = "paid" }, ids: [1, 2] })
    end
  end

  describe "with both if and unless" do
    it "is an error that names the whole path" do
      field = proc { string :title, if: ->(**) { true }, unless: ->(**) { false } }

      expect { build_contract(request: proc { array(:posts, &field) }) }.to raise_definition(
        "Attribute 'posts[].title' cannot have both 'if' and 'unless' options. Use only one conditional option."
      )
    end
  end

  describe "with several errors in one attribute" do
    it "names what is wrong in the declaration before a wrong option", :aggregate_failures do
      expect { build_contract(request: proc { string("a", :b, foo: 1) { string :title } }) }
        .to raise_definition('Attribute name must be a Symbol, got String: "a"')
      expect { build_contract(request: proc { string :a, :b, foo: 1 }) }
        .to raise_definition("Unknown helpers for attribute 'a': :b. Known helpers: :required, :optional")
    end

    it "names the unknown option first" do
      expect { build_contract(request: proc { object :post, foo: 1, as: "a", if: 1, unless: 1 }) }
        .to be_unknown_option("foo", "post")
    end
  end

  describe "the check" do
    let(:entity) { define_entity { array(:posts) { string :status, in: %w[draft published], default: "draft" } } }
    let(:status) { entity.collection_of_attributes.first.collection_of_attributes.first }
    let(:options) { [entity.collection_of_attributes.first, status].map(&:option_orchestrator) }

    before { options.each { |option| allow(option).to receive(:validate_schema!).and_call_original } }

    it "does not run on a request", :aggregate_failures do
      contract = build_contract(request: entity, response: entity)
      tools = Treaty::Entity::Attribute::Tools
      rules = [tools::DeclarationRules, tools::AttributeRules, tools::CollectionRules]
      default = status.option_orchestrator.default
      rules.each { |rule| allow(rule).to receive(:check!).and_call_original }
      allow(default).to receive(:validate_with!).and_call_original
      posts = [{}, { status: "published" }]

      contract.call(params: { posts: }, returns: { posts: })

      rules.each { |rule| expect(rule).not_to have_received(:check!) }
      options.each { |option| expect(option).not_to have_received(:validate_schema!) }
      expect(default).not_to have_received(:validate_with!)
    end

    it "does not run on the attributes of an entity where the entity is used", :aggregate_failures do
      build_contract(request: entity, response: entity)

      options.each { |option| expect(option).not_to have_received(:validate_schema!) }
    end
  end

  describe "with a name that is not a Symbol" do
    { "title" => 'String: "title"', nil => "NilClass: nil" }.each do |name, shown|
      it "is an error: #{name.inspect}" do
        expect { build_contract(request: proc { array(:rows) { string name } }) }
          .to raise_definition("Attribute name must be a Symbol, got #{shown}")
      end
    end
  end

  describe "with a block that its type does not take" do
    it "is an error that names the types that take one" do
      expect { define_entity { array(:rows) { string(:_self) { string :title } } } }.to raise_definition(
        "Attribute 'rows[]' of type 'string' cannot have a block. Blocks are only supported for: object, array"
      )
    end

    it "names an unknown type rather than its block" do
      expect { build_contract(request: proc { attribute(:post, :objct) { string :title } }) }.to raise_definition(
        "Unknown type 'objct' for attribute 'post'. " \
        "Allowed types: integer, string, boolean, object, array, date, time, datetime"
      )
    end
  end

  it "points at the line of the attribute inside of several blocks", :aggregate_failures do
    line = nil
    declaration = proc do
      object :post do
        array :comments do
          line = __LINE__ + 1
          string :name, cast: "integer"
        end
      end
    end

    expect { build_contract(request: declaration) }.to raise_error(Treaty::Exceptions::Definition) { |error|
      place = error.backtrace_locations.find { |location| !location.path.start_with?("#{Treaty::Engine.root}/lib/") }

      expect(error.message).to eq("Option 'cast' for attribute 'post.comments[].name' must be a Symbol. Got: String")
      expect([place.path, place.lineno]).to eq([__FILE__, line])
    }
  end
end
