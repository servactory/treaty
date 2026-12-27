# frozen_string_literal: true

RSpec.describe "Declaration of versions" do # rubocop:disable RSpec/DescribeClass
  let(:body) do
    proc do
      request { string :unused, :optional }
      response(200) { string :unused, :optional }
      delegate_to ->(**) { {} }
    end
  end

  it "rejects two default versions" do
    version_body = body

    expect do
      define_treaty do
        version(1, default: true, &version_body)
        version(2, default: true, &version_body)
      end
    end.to raise_declaration_error(
      "TestTreaty: Versions 1 and 2 are both the default. Only one version can be the default"
    )
  end

  describe "in a contract that has a class method `call`" do
    def define_versions(defaults)
      version_body = body

      define_treaty do
        define_singleton_method(:call) { |*| raise("Called") }

        defaults.each { |number, default| version(number, default:, &version_body) }
      end
    end

    it "names the contract with two default versions and does not call it" do
      expect { define_versions({ 1 => true, 2 => true }) }.to raise_declaration_error(
        "TestTreaty: Versions 1 and 2 are both the default. Only one version can be the default"
      )
    end

    it "names the contract with an incorrect default and the class of the value, and calls neither" do
      stub_const("Setting", Class.new { def self.call(*) = raise("Called") })

      expect { define_versions({ 1 => Setting.new }) }.to raise_declaration_error(
        "TestTreaty, version 1: Option 'default' must be true or false, or a lambda that returns one of them, " \
        "got: Setting"
      )
    end
  end

  it "rejects a default version that is deprecated" do
    version_body = body

    expect do
      define_treaty do
        version 2, default: true do
          deprecated true
          instance_eval(&version_body)
        end
      end
    end.to raise_declaration_error(
      "Version 2 cannot be both default and deprecated. A default version must be active and usable. " \
      "Either remove 'default: true' or remove the 'deprecated' declaration."
    )
  end

  it "rejects an unknown method" do
    version_body = body

    expect do
      define_treaty do
        version 1 do
          instance_eval(&version_body)
          reqest { string :title }
        end
      end
    end.to raise_declaration_error(
      "Unknown method 'reqest' in version 1. " \
      "Available methods: summary, deprecated, request, response, delegate_to"
    )
  end

  def raise_definition(message)
    raise_with_status(Treaty::Exceptions::Definition, 500, message)
  end

  describe "with an incorrect number" do
    {
      "v2" => 'String: "v2"',
      "" => 'String: ""',
      "  " => 'String: "  "',
      "1..0" => 'String: "1..0"',
      "1\xFF" => 'String: "1\xFF"',
      nil => "NilClass: nil",
      [] => "Array: []",
      [1, nil] => "Array: [1, nil]",
      -1 => "Integer: -1"
    }.each do |number, shown|
      it "rejects #{number.inspect}" do
        version_body = body

        expect { define_treaty { version(number, &version_body) } }
          .to raise_definition("Version number is invalid, got #{shown}")
      end
    end
  end

  describe "with a number that is taken" do
    { 1 => "1.0.0", "1.0.0" => 1, [2, 0] => 2 }.each do |first, second|
      it "rejects version #{second.inspect} after version #{first.inspect} and names the place", :aggregate_failures do
        version_body = body
        line = nil

        expect do
          define_treaty do
            version(first, &version_body).then { line = __LINE__ }
            version(second, &version_body)
          end
        end.to raise_error(Treaty::Exceptions::Definition) { |error|
          expect(error.message).to eq(
            "Version #{second} is already declared as #{Array(first).join('.')} at #{__FILE__}:#{line}"
          )
        }
      end
    end
  end

  describe "with an incorrect default" do
    { "yes" => "String", nil => "NilClass", 1 => "Integer" }.each do |default, type|
      it "rejects #{default.inspect}" do
        version_body = body

        expect { define_treaty { version(1, default:, &version_body) } }.to raise_definition(
          "TestTreaty, version 1: Option 'default' must be true or false, or a lambda that returns one of them, " \
          "got: #{type}"
        )
      end
    end
  end

  describe "with an incorrect deprecated" do
    {
      'deprecated "yes"' => [proc { deprecated "yes" }, "String"],
      "deprecated without a condition" => [proc { deprecated }, "NilClass"],
      "deprecated 1" => [proc { deprecated 1 }, "Integer"]
    }.each do |title, (declaration, type)|
      it "rejects #{title}" do
        expect { define_treaty { version(1, &declaration) } }
          .to raise_definition("Option 'deprecated' of version 1 must be true, false, or a Proc, got: #{type}")
      end
    end
  end

  describe "with a statement that is there twice" do
    {
      "deprecated true and deprecated false" => [
        proc { [true, false].each { |condition| deprecated condition } }, "Version 1 has more than one deprecated"
      ],
      "deprecated false and a block" => [
        proc { deprecated(false).then { deprecated { true } } }, "Version 1 has more than one deprecated"
      ],
      "deprecated false with a block" => [
        proc { deprecated(false) { true } }, "Version 1 has more than one deprecated"
      ],
      "summary" => [
        proc { %w[First Second].each { |text| summary text } }, "Version 1 has more than one summary"
      ],
      "delegate_to" => [
        proc { 2.times { delegate_to ->(**) { {} } } },
        "Version 1 has more than one delegate_to. A version has only one executor"
      ],
      "response with another status" => [
        proc { [201, 422].each { |status| response status } },
        "Version 1 cannot have both response 201 and response 422. A version has only one response status"
      ],
      "response with a symbol for another status" => [
        proc { %i[created ok].each { |status| response status } },
        "Version 1 cannot have both response :created and response :ok. A version has only one response status"
      ]
    }.each do |title, (declaration, message)|
      it "rejects #{title}" do
        expect { define_treaty { version(1, &declaration) } }.to raise_definition(message)
      end
    end
  end

  describe "without a response" do
    let(:message) do
      "Response is not defined for version 1. Add `response 200 do ... end`, or `response 204` for an empty body"
    end

    it "rejects a version that only has a service" do
      expect do
        define_treaty do
          version 1 do
            request { string :title }
            delegate_to ->(**) { {} }
          end
        end
      end.to raise_definition(message)
    end

    it "rejects a version without a block" do
      expect { define_treaty { version 1 } }.to raise_definition(message)
    end
  end

  describe "with an incorrect status of the response" do
    {
      nil => "NilClass: nil",
      999 => "Integer: 999",
      99 => "Integer: 99",
      600 => "Integer: 600",
      "201" => 'String: "201"',
      200.0 => "Float: 200.0",
      foo: "Symbol: :foo"
    }.each do |status, shown|
      it "rejects #{status.inspect}" do
        expect { define_treaty { version(1) { response status } } }.to raise_definition(
          "Response status must be an Integer from 100 to 599 or a Symbol known to Rack, got #{shown}"
        )
      end
    end

    it "rejects an entity in its place" do
      entity = define_entity("PostEntity") { string :title }

      expect { define_treaty { version(1) { response entity } } }.to raise_definition(
        "Response status must be an Integer from 100 to 599 or a Symbol known to Rack, got Class: PostEntity"
      )
    end

    it "does not ask a model in its place about its columns" do
      model = stub_const("Account", Class.new { def self.inspect = raise("No connection") })

      expect { define_treaty { version(1) { response model } } }.to raise_definition(
        "Response status must be an Integer from 100 to 599 or a Symbol known to Rack, got Class: Account"
      )
    end
  end

  describe "with an incorrect service" do
    { 1 => "1", "2.0" => "2.0", [1, 0, 0, :rc1] => "1.0.0.rc1" }.each do |number, shown|
      it "rejects version #{number.inspect} without one and shows its number" do
        expect { define_treaty { version(number) { response 204 } } }
          .to raise_definition("Executor is not defined for version #{shown}")
      end
    end

    ["", :""].each do |name|
      it "rejects the name #{name.inspect}" do
        expect { define_treaty_with_executor(name) }.to raise_definition("Executor cannot be an empty string")
      end
    end

    {
      "a number" => [5, "Integer"],
      "nil" => [nil, "NilClass"],
      "an object with the method call" => [Struct.new(:name) { def call(**) = {} }.new, "Caller"],
      "a method" => [Kernel.method(:puts), "Method"],
      "an empty hash" => [{}, "Hash"],
      "a hash with two services" => [{ String => :new, Array => :new }, "Hash"],
      "a hash with another option" => [{ String => :new, return: :data }, "Hash"],
      "a hash whose method is not a symbol" => [{ String => "new" }, "Hash"],
      "a hash with a number" => [{ 5 => :call }, "Integer"]
    }.each do |title, (service, type)|
      it "rejects #{title}" do
        stub_const("Caller", service.class) if type == "Caller"

        expect { define_treaty_with_executor(service) }.to raise_definition(
          "Invalid executor type: #{type}. Expected Proc, Class, Module, String, Symbol, " \
          "or a Hash with one service and its method name as a Symbol"
        )
      end
    end
  end

  describe "with a class of an object in the request" do
    let!(:account) { stub_const("Account", Class.new) }

    def message(path, type = "Account")
      "Option 'type' for attribute '#{path}' cannot be #{type} in a request, which carries only hashes"
    end

    it "rejects it" do
      type = account

      expect { build_contract(request: proc { object(:author, type:) { string :name } }) }
        .to raise_definition(message("author"))
    end

    it "rejects a module that a hash does not include" do
      expect { build_contract(request: proc { object(:author, type: Comparable) { string :name } }) }
        .to raise_definition(message("author", "Comparable"))
    end

    it "names the whole path of one that comes from an entity" do
      type = account
      author = define_entity("AuthorEntity") { object(:account, type:) { string :id } }
      comment = define_entity("CommentEntity") { object(:author) { use_entity author } }

      expect do
        build_contract(
          request: proc { object(:post) { array(:comments) { use_entity comment } } }
        )
      end.to raise_definition(message("post.comments[].author.account"))
    end

    it "names an element of an array and an attribute of a group", :aggregate_failures do
      type = account

      expect { build_contract(request: proc { array(:rows) { object(:_self, type:) { string :id } } }) }
        .to raise_definition(message("rows[]"))
      expect { build_contract(request: proc { object(:_self) { object(:author, type:) { string :id } } }) }
        .to raise_definition(message("author"))
    end

    it "accepts classes that a hash can be", :aggregate_failures do
      [Hash, Enumerable, ActiveSupport::HashWithIndifferentAccess].each do |type|
        contract = build_contract(request: proc { object(:author, type:) { string :name } })
        params = { author: { name: "Ann" }.with_indifferent_access }

        expect(contract.request(params)).to eq(author: { name: "Ann" })
      end
    end
  end

  it "points at the line of the version", :aggregate_failures do
    line = nil

    expect do
      define_treaty do
        line = __LINE__ + 1
        version 1 do
          response 204
        end
      end
    end.to raise_error(Treaty::Exceptions::Definition) { |error|
      place = error.backtrace_locations.find { |location| !location.path.start_with?("#{Treaty::Engine.root}/lib/") }

      expect([place.path, place.lineno]).to eq([__FILE__, line])
    }
  end
end
