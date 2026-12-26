# frozen_string_literal: true

RSpec.describe "Declaration of options" do # rubocop:disable RSpec/DescribeClass
  known = "Known options: type, required, inclusion, format, transform, cast, computed, default, as, if, unless"
  formats = "Allowed formats: uuid, email, password, duration, date, datetime, time, boolean"
  castable = "integer, string, boolean, date, time, datetime"
  only_message = { message: "Own text" }

  def be_wrong(text)
    raise_with_status(Treaty::Exceptions::Definition, 500, text)
  end

  def be_unknown_option(option, path)
    be_wrong(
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
    ]
  }.each do |title, (declaration, text)|
    it "with #{title} is an error" do
      expect { build_contract(request: declaration) }.to be_wrong(text)
    end
  end

  %i[transform computed if unless].each do |option|
    { "a string" => %w[strip String], "only a message" => [only_message, "Hash"] }.each do |title, (value, shown)|
      it "with #{title} for #{option} is an error" do
        expect { build_contract(request: proc { string :title, option => value }) }
          .to be_wrong("Option '#{option}' for attribute 'title' must be a Proc or Lambda. Got: #{shown}")
      end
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
          .to be_wrong("Option 'cast' for attribute 'field' does not support conversion from '#{from}' to '#{to}'")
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

        expect { build_contract(request: proc { instance_exec(field, &container) }) }.to be_wrong(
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

    expect { build_contract(request: proc { attribute :price, Money }) }.to be_wrong(
      "Unknown type 'Money' for attribute 'price'. " \
      "Allowed types: integer, string, boolean, object, array, date, time, datetime"
    )
  end

  describe "with several errors in one attribute" do
    it "names the unknown option first" do
      expect { build_contract(request: proc { object :post, foo: 1, as: "a", if: 1, unless: 1 }) }
        .to be_unknown_option("foo", "post")
    end

    it "names two conditions before a wrong value" do
      expect { build_contract(request: proc { object :post, as: "a", if: 1, unless: 1 }) }.to be_wrong(
        "Attribute 'post' cannot have both 'if' and 'unless' options. Use only one conditional option."
      )
    end

    it "names wrong values in the order in which the options run, before the missing block" do
      expect { build_contract(request: proc { object :post, as: "a", transform: "b", in: [] }) }
        .to be_wrong("Option 'inclusion' for attribute 'post' must have a non-empty array of allowed values")
    end

    it "names a wrong option before an error in the block" do
      expect { build_contract(request: proc { object(:post, as: "a") { string :title, foo: 1 } }) }
        .to be_wrong("Option 'as' for attribute 'post' must be a Symbol. Got: String")
    end
  end

  describe "the check" do
    def checks_during(&)
      checks = []
      trace = TracePoint.new(:call) do |call|
        checks << call.method_id if %i[validate_schema! check!].include?(call.method_id)
      end
      trace.enable(&)

      checks.uniq
    end

    let(:declaration) do
      proc do
        object(:post) { array(:tags) { string :_self, in: %w[ruby rails] } }
        object(:_self) { string :title, transform: ->(value:) { value.strip } }
      end
    end

    it "runs when a contract is declared and never on a request", :aggregate_failures do
      contract = nil
      data = { post: { tags: %w[ruby] }, title: " Hello " }
      declared = checks_during { contract = build_contract(request: declaration, response: declaration) }
      called = checks_during { 2.times { contract.call(params: data, returns: data) } }

      expect(declared).to contain_exactly(:validate_schema!, :check!)
      expect(called).to be_empty
    end

    it "does not run on the attributes of an entity where the entity is used" do
      entity = define_entity(&declaration)

      expect(checks_during { build_contract(request: entity, response: proc {}) }).not_to include(:validate_schema!)
    end
  end
end
