# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Base do
  known = "Known options: type, required, inclusion, format, transform, cast, computed, default, as, if, unless"
  formats = "Allowed formats: uuid, email, password, duration, date, datetime, time, boolean"
  castable = "integer, string, boolean, date, time, datetime"
  helpers = "Known helpers: :required, :optional"
  only_message = { message: "Own text" }

  def be_unknown_option(option, path)
    raise_definition(
      "Unknown options for attribute '#{path}': #{option}. " \
      "Known options: type, required, inclusion, format, transform, cast, computed, default, as, if, unless"
    )
  end

  {
    "an unknown option" => [
      proc { string :title, requred: true },
      "Unknown options for attribute 'title': requred. #{known}"
    ],
    "a helper written as an option" => [
      proc { string :title, optional: true },
      "Unknown options for attribute 'title': optional. #{known}"
    ],
    "several unknown options" => [
      proc { string :title, foo: 1, required: true, bar: 2 },
      "Unknown options for attribute 'title': foo, bar. #{known}"
    ],
    "an unknown type" => [
      proc { attribute :title, :strng },
      "Unknown type 'strng' for attribute 'title'. " \
      "Allowed types: integer, string, boolean, object, array, date, time, datetime"
    ],
    "in with an empty list" => [
      proc { string :status, in: [] },
      "Option 'inclusion' for attribute 'status' must have a non-empty array of allowed values"
    ],
    "in with a range" => [
      proc { integer :page, in: 1..10 },
      "Option 'inclusion' for attribute 'page' must have a non-empty array of allowed values"
    ],
    "in without a list" => [
      proc { string :status, in: only_message },
      "Option 'inclusion' for attribute 'status' must have a non-empty array of allowed values"
    ],
    "format of an attribute that is not a string" => [
      proc { integer :code, format: :email },
      "Option 'format' for attribute 'code' can only be used with String type. Current type: integer"
    ],
    "an unknown format" => [
      proc { string :email, format: :emial },
      "Unknown format 'emial' for attribute 'email'. #{formats}"
    ],
    "format without a format" => [
      proc { string :email, format: only_message },
      "Unknown format '#{only_message}' for attribute 'email'. #{formats}"
    ],
    "as with a string" => [
      proc { string :title, as: "name" },
      "Option 'as' for attribute 'title' must be a Symbol. Got: String"
    ],
    "as without a name" => [
      proc { string :title, as: only_message },
      "Option 'as' for attribute 'title' must be a Symbol. Got: Hash"
    ],
    "cast with a string" => [
      proc { string :age, cast: "integer" },
      "Option 'cast' for attribute 'age' must be a Symbol. Got: String"
    ],
    "cast without a type" => [
      proc { string :age, cast: only_message },
      "Option 'cast' for attribute 'age' must be a Symbol. Got: Hash"
    ],
    "cast of an array" => [
      proc { array(:tags, cast: :string) { string :_self } },
      "Option 'cast' for attribute 'tags' cannot be used with type 'array'. Casting is only supported for: #{castable}"
    ],
    "cast of an object" => [
      proc { object(:post, cast: :string) { string :title } },
      "Option 'cast' for attribute 'post' cannot be used with type 'object'. Casting is only supported for: #{castable}"
    ],
    "cast to an array" => [
      proc { string :tags, cast: :array },
      "Option 'cast' for attribute 'tags' cannot cast to 'array'. Supported target types: #{castable}"
    ],
    "cast to an unknown type" => [
      proc { string :price, cast: :money },
      "Option 'cast' for attribute 'price' cannot cast to 'money'. Supported target types: #{castable}"
    ],
    "an unknown helper" => [
      proc { string :id, :requird },
      "Unknown helpers for attribute 'id': :requird. #{helpers}"
    ],
    "several unknown helpers" => [
      proc { string :id, "required", :required, nil },
      "Unknown helpers for attribute 'id': \"required\", nil. #{helpers}"
    ],
    "the helpers required and optional" => [
      proc { string :title, :required, :optional },
      "Attribute 'title' is declared both required and optional"
    ],
    "the helper required next to required: false" => [
      proc { string :title, :required, required: false },
      "Attribute 'title' is declared both required and optional"
    ],
    "the helper optional next to the full form of required" => [
      proc { object(:post) { string :title, :optional, required: { is: true, **only_message } } },
      "Attribute 'post.title' is declared both required and optional"
    ],
    "in next to inclusion" => [
      proc { string :status, in: %w[draft], inclusion: %w[published] },
      "Options 'in' and 'inclusion' for attribute 'status' are one option. Keep one of them"
    ],
    "inclusion next to in with the same list" => [
      proc { object(:post) { string :status, inclusion: %w[draft], required: true, in: %w[draft] } },
      "Options 'inclusion' and 'in' for attribute 'post.status' are one option. Keep one of them"
    ],
    "in next to inclusion with an unknown key" => [
      proc { string :status, in: %w[draft], inclusion: { in: %w[draft], mesage: "Own text" } },
      "Options 'in' and 'inclusion' for attribute 'status' are one option. Keep one of them"
    ],
    "required without a value" => [
      proc { string :title, required: only_message },
      "Option 'required' for attribute 'title' is a hash without the key 'is'"
    ],
    "a helper and required without a value" => [
      proc { string :title, :required, required: only_message },
      "Option 'required' for attribute 'title' is a hash without the key 'is'"
    ],
    "required with a string" => [
      proc { string :title, required: "yes" },
      "Option 'required' for attribute 'title' must be true or false. Got: String"
    ],
    "required with nil" => [
      proc { string :title, required: nil },
      "Option 'required' for attribute 'title' must be true or false. Got: NilClass"
    ],
    "required with nil in the full form" => [
      proc { string :title, required: { is: nil, **only_message } },
      "Option 'required' for attribute 'title' must be true or false. Got: NilClass"
    ],
    "the class of another type" => [
      proc { string :age, type: Integer },
      "Option 'type' for attribute 'age' contradicts its declared type 'string'. Got: Integer"
    ],
    "a class for an array" => [
      proc { array(:rows, type: Hash) { string :title } },
      "Option 'type' for attribute 'rows' contradicts its declared type 'array'. Got: Hash"
    ],
    "the class of its own type" => [
      proc { string :title, type: String },
      "Option 'type' for attribute 'title' contradicts its declared type 'string'. Got: String"
    ],
    "the class of its own type next to a message" => [
      proc { string :title, type: { is: String, **only_message } },
      "Option 'type' for attribute 'title' contradicts its declared type 'string'. Got: String"
    ],
    "the name of another type" => [
      proc { object(:post, type: :string) { string :title } },
      "Option 'type' for attribute 'post' contradicts its declared type 'object'. Got: :string"
    ],
    "the type nil" => [
      proc { string :title, type: nil },
      "Option 'type' for attribute 'title' contradicts its declared type 'string'. Got: nil"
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
      proc { object(:post, in: ["draft", nil, [1]]) { string :title } },
      "Option 'inclusion' for attribute 'post' has no value of type 'object', so every value is rejected. " \
      "Allowed values: draft, , [1]"
    ],
    "in with symbols in place of objects" => [
      proc { object(:post, in: [:draft]) { string :title } },
      "Option 'inclusion' for attribute 'post' has no value of type 'object', so every value is rejected. " \
      "Allowed values: draft"
    ]
  }.each do |title, (declaration, text)|
    it "with #{title} is an error" do
      expect { build_contract(request: declaration) }.to raise_definition(text)
    end
  end

  %i[transform computed if unless].each do |option|
    { "a string" => %w[strip String], "only a message" => [only_message, "Hash"] }.each do |title, (value, shown)|
      it "with #{title} for #{option} is an error" do
        expect { build_contract(request: proc { string :title, option => value }) }
          .to raise_definition("Option '#{option}' for attribute 'title' must be a Proc or Lambda. Got: #{shown}")
      end
    end
  end

  describe "with an unknown key in the full form" do
    {
      type: [{ is: :string }, "type", "is"],
      required: [{ is: true }, "required", "is"],
      in: [{ in: %w[draft] }, "inclusion", "in"],
      inclusion: [{ in: %w[draft] }, "inclusion", "in"],
      format: [{ is: :email }, "format", "is"],
      transform: [{ is: ->(value:) { value } }, "transform", "is"],
      cast: [{ to: :integer }, "cast", "to"],
      computed: [{ is: ->(**) { "Hello" } }, "computed", "is"],
      as: [{ is: :name }, "as", "is"],
      if: [{ is: ->(**) { true } }, "if", "is"],
      unless: [{ is: ->(**) { true } }, "unless", "is"]
    }.each do |key, (value, option, value_key)|
      it "is an error in #{key}" do
        declaration = proc { string :title, key => { **value, mesage: "Own text" } }

        expect { build_contract(request: declaration) }.to raise_definition(
          "Unknown keys in option '#{option}' for attribute 'title': mesage. Known keys: #{value_key}, message"
        )
      end
    end

    it "is an error if a known key is a string, and the text shows the difference" do
      declaration = proc { string :title, required: { is: true, "message" => "Own text", foo: 1 } }

      expect { build_contract(request: declaration) }.to raise_definition(
        "Unknown keys in option 'required' for attribute 'title': \"message\", foo. Known keys: is, message"
      )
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

    TypeCatalog.types.each do |type|
      it "allows #{type} to name its own type", :aggregate_failures do
        block = TypeCatalog.fetch(type).block

        [type, { is: type }, { is: type, message: "Own text" }].each do |named|
          expect { build_contract(request: proc { attribute(:field, type, type: named, &block) }) }.not_to raise_error
        end
      end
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

  {
    boolean: %i[date time datetime],
    date: %i[boolean],
    time: %i[boolean],
    datetime: %i[boolean]
  }.each do |from, targets|
    targets.each do |to|
      it "with cast from #{from} to #{to} is an error" do
        expect { build_contract(request: proc { attribute :field, from, cast: to }) }
          .to raise_definition(
            "Option 'cast' for attribute 'field' does not support conversion from '#{from}' to '#{to}'"
          )
      end
    end
  end

  describe "with both if and unless" do
    {
      "in the root" => [proc { |field| instance_eval(&field) }, "title"],
      "in an object" => [proc { |field| object(:post, &field) }, "post.title"],
      "in an element of an array" => [proc { |field| array(:posts, &field) }, "posts[].title"]
    }.each do |place, (container, path)|
      it "is an error #{place}" do
        field = proc { string :title, if: ->(**) { true }, unless: ->(**) { false } }

        expect { build_contract(request: proc { instance_exec(field, &container) }) }.to raise_definition(
          "Attribute '#{path}' cannot have both 'if' and 'unless' options. Use only one conditional option."
        )
      end
    end
  end

  describe "with an option named like something inside of the gem" do
    %i[foo level nesting_level name path collection].each do |option|
      it "is an unknown option: #{option}", :aggregate_failures do
        expect { build_contract(request: proc { string :title, option => 1 }) }.to be_unknown_option(option, "title")
        expect { build_contract(request: proc { attribute :title, :string, option => 1 }) }
          .to be_unknown_option(option, "title")
        expect { build_contract(request: proc { object(:post) { string :title, option => 1 } }) }
          .to be_unknown_option(option, "post.title")
      end
    end
  end

  it "does not call a class that is given as a type" do
    stub_const("Money", Class.new { def self.call(*) = raise("Called") })

    expect { build_contract(request: proc { attribute :price, Money }) }.to raise_definition(
      "Unknown type 'Money' for attribute 'price'. " \
      "Allowed types: integer, string, boolean, object, array, date, time, datetime"
    )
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

    it "names two conditions before a wrong value" do
      expect { build_contract(request: proc { object :post, as: "a", if: 1, unless: 1 }) }.to raise_definition(
        "Attribute 'post' cannot have both 'if' and 'unless' options. Use only one conditional option."
      )
    end

    it "names wrong values in the order in which the options run, before the missing block" do
      expect { build_contract(request: proc { object :post, as: "a", transform: "b", in: [] }) }
        .to raise_definition("Option 'inclusion' for attribute 'post' must have a non-empty array of allowed values")
    end

    it "names a wrong option before an error in the block" do
      expect { build_contract(request: proc { object(:post, as: "a") { string :title, foo: 1 } }) }
        .to raise_definition("Option 'as' for attribute 'post' must be a Symbol. Got: String")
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
    { "title" => 'String: "title"', nil => "NilClass: nil", 1 => "Integer: 1" }.each do |name, shown|
      ContractHelper::PLACES.each do |place, declare|
        it "is an error in #{place}: #{name.inspect}", :aggregate_failures do
          text = "Attribute name must be a Symbol, got #{shown}"

          expect { declare.call(self, proc { string name }) }.to raise_definition(text)
          expect { declare.call(self, proc { array(:rows) { attribute(name, :object) { string :id } } }) }
            .to raise_definition(text)
        end
      end
    end
  end

  describe "with a block that its type does not take" do
    TypeCatalog.scalar_types.each do |type|
      it "is an error for #{type}", :aggregate_failures do
        text = "of type '#{type}' cannot have a block. Blocks are only supported for: object, array"

        expect { build_contract(request: proc { attribute(:field, type) { string :title } }) }
          .to raise_definition("Attribute 'field' #{text}")
        expect { define_entity { array(:rows) { attribute(:_self, type) { string :title } } } }
          .to raise_definition("Attribute 'rows[]' #{text}")
      end
    end

    it "names an unknown type rather than its block" do
      expect { build_contract(request: proc { attribute(:post, :objct) { string :title } }) }.to raise_definition(
        "Unknown type 'objct' for attribute 'post'. " \
        "Allowed types: integer, string, boolean, object, array, date, time, datetime"
      )
    end
  end

  describe "with an error inside of several blocks" do
    let(:declaration) do
      proc do
        string :title

        object :post do
          array :comments do
            object :author do
              string :name, cast: "integer"
            end
          end
        end
      end
    end

    def first_line_outside_of_the_gem(error)
      line = error.backtrace_locations.find { |location| !location.path.start_with?("#{Treaty::Engine.root}/lib/") }

      [line.path, line.lineno]
    end

    ContractHelper::PLACES.each do |place, declare|
      it "names the whole path and points at the line of the attribute in #{place}", :aggregate_failures do
        expect { declare.call(self, declaration) }.to raise_error(Treaty::Exceptions::Definition) { |error|
          expect(error.message)
            .to eq("Option 'cast' for attribute 'post.comments[].author.name' must be a Symbol. Got: String")
          expect(first_line_outside_of_the_gem(error)).to eq([__FILE__, declaration.source_location.last + 6])
        }
      end
    end

    it "points at the line of an object without attributes", :aggregate_failures do
      line = nil
      declaration = proc do
        object :post do
          line = __LINE__ + 1
          object :author do
            # It has no attributes on purpose.
          end
          string :title
        end
      end

      expect { build_contract(request: declaration) }.to raise_error(Treaty::Exceptions::Definition) { |error|
        expect(first_line_outside_of_the_gem(error)).to eq([__FILE__, line])
      }
    end
  end
end
