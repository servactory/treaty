# frozen_string_literal: true

RSpec.describe Treaty::Action::Versions::Factory do
  let(:body) do
    proc do
      request { string :unused, :optional }
      response(200) { string :unused, :optional }
      delegate_to ->(**) { {} }
    end
  end

  let(:post) { { id: "1", title: "Hello" } }

  def raise_definition(message)
    raise_with_status(Treaty::Exceptions::Definition, 500, message)
  end

  def define_treaty_with_responses(post, first_status, second_status)
    define_treaty do
      version 1 do
        request { string :unused, :optional }
        response(first_status) { string :id }
        response(second_status) { string :title }
        delegate_to ->(**) { post }
      end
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

  [[201, 201], [201, :created], [:created, 201]].each do |first_status, second_status|
    it "adds attributes of response #{second_status.inspect} to response #{first_status.inspect}" do
      treaty = define_treaty_with_responses(post, first_status, second_status)

      expect(treaty.call!(version: "1", params: {}).data).to eq(id: "1", title: "Hello")
    end
  end

  it "accepts a symbol as the status" do
    answer = post
    treaty = define_treaty do
      version 1 do
        request { string :unused, :optional }
        response :created do
          string :id
          string :title
        end
        delegate_to ->(**) { answer }
      end
    end

    expect(treaty.call!(version: "1", params: {}).data).to eq(id: "1", title: "Hello")
  end

  { [201, :created] => 201, [:created, 201] => :created }.each do |(first_status, second_status), status|
    it "answers with #{status.inspect} if it is written before #{second_status.inspect}" do
      treaty = define_treaty_with_responses(post, first_status, second_status)

      expect(treaty.call!(version: "1", params: {}).status).to eq(status)
    end
  end

  it "accepts a name of a status that Rack has replaced" do
    allow(Rack::Utils).to receive(:warn)
    treaty = define_treaty_with_responses(post, 422, :unprocessable_entity)

    expect(treaty.call!(version: "1", params: {}).data).to eq(id: "1", title: "Hello")
  end

  it "does not change together with the strings it was declared with" do
    text = +"First"
    path = +"posts/create_service"
    treaty = define_treaty do
      version 1 do
        summary text
        response 204
        delegate_to path
      end
    end
    [text, path].each { |string| string << "!" }

    expect(treaty.info.versions.first).to include(
      summary: "First", executor: { executor: "posts/create_service", method: :call }
    )
  end

  describe "a version that has just been loaded" do
    let(:treaty) do
      define_treaty do
        version 1 do
          request { object(:post) { string :title, transform: ->(value:) { value.strip } } }
          response(200) { object(:post) { string :title, transform: ->(value:) { value.upcase } } }
          delegate_to ->(params:) { params }
        end
      end
    end
    let(:version) { treaty.send(:collection_of_versions).find(&:itself) }
    let(:sides) { [version.request_factory, version.response_factory] }

    it "cannot be changed", :aggregate_failures do
      expect([version, version.executor, *sides, *sides.map(&:collection_of_attributes)]).to all(be_frozen)
      expect { version.summary("Late") }.to raise_error(FrozenError)
      expect { version.request { string :late } }.to raise_error(FrozenError)
      expect { version.response(200) { string :late } }.to raise_error(FrozenError)
    end

    it "is ready for requests", :aggregate_failures do
      sides.map(&:collection_of_attributes).each do |attributes|
        expect(attributes.validator).to equal(attributes.validator)
        expect(attributes.transformer).to equal(attributes.transformer)
      end
    end

    it "answers its first two requests at once" do
      treaty
      start = Queue.new
      requests = %w[first second].map do |title|
        Thread.new do
          start.pop
          treaty.call!(version: "1", params: { post: { title: " #{title} " } }).data
        end
      end
      2.times { start << true }

      expect(requests.map(&:value)).to eq([{ post: { title: "FIRST" } }, { post: { title: "SECOND" } }])
    end
  end

  describe "a deprecated version" do
    def define_treaty_with(number = 1, &declaration)
      define_treaty do
        version number do
          instance_eval(&declaration)
          response(200) { string :id }
          delegate_to ->(**) { { id: "1" } }
        end
      end
    end

    def be_switched_off(number = "1")
      raise_with_status(
        Treaty::Exceptions::Deprecated, 410, "Version #{number} is deprecated and cannot be used"
      )
    end

    it "is one whose block returns a truthy value other than true" do
      treaty = define_treaty do
        version 1 do
          deprecated { "1.0" }
          request { string :unused, :optional }
          response(200) { string :unused, :optional }
          delegate_to ->(**) { {} }
        end
      end

      expect { treaty.call!(version: "1", params: {}) }.to raise_error(Treaty::Exceptions::Deprecated)
    end

    {
      "a block" => ->(condition) { proc { deprecated(&condition) } },
      "a lambda" => ->(condition) { proc { deprecated(condition) } }
    }.each do |title, declaration|
      it "is found anew on every request if #{title} tells it", :aggregate_failures do
        switched_off = false
        treaty = define_treaty_with(&declaration.call(-> { switched_off }))

        expect(treaty.call!(version: "1", params: {}).data).to eq(id: "1")
        switched_off = true
        expect { treaty.call!(version: "1", params: {}) }.to be_switched_off
        switched_off = nil
        expect(treaty.call!(version: "1", params: {}).data).to eq(id: "1")
      end
    end

    it "is asked once, and only if the request names it or gets it by default", :aggregate_failures do
      called = []
      treaty = define_treaty do
        [1, 2].each do |number|
          version number, default: number == 2 do
            deprecated { (called << number).empty? }
            response 204
            delegate_to ->(**) { {} }
          end
        end
      end

      expect(called).to be_empty
      treaty.call!(version: "1", params: {})
      expect(called).to eq([1])
      treaty.call!(version: nil, params: {})
      expect(called).to eq([1, 2])
    end

    { "1.0" => 1, "2" => "2.0.0" }.each do |requested, declared|
      it "is named as in the contract, version #{declared.inspect} for a request for #{requested}" do
        treaty = define_treaty_with(declared) { deprecated true }

        expect { treaty.call!(version: requested, params: {}) }.to be_switched_off(declared)
      end
    end

    it "is an error of the application if the lambda fails" do
      treaty = define_treaty_with(2) { deprecated { raise "No connection" } }

      expect { treaty.call!(version: "2", params: {}) }.to raise_with_status(
        Treaty::Exceptions::Execution, 500, "Option 'deprecated' of version 2 raised RuntimeError (No connection)"
      ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
    end

    it "rejects the request if the exception of the lambda has a status in Rails" do
      treaty = define_treaty_with { deprecated { raise ActiveRecord::RecordNotFound, "No settings" } }

      expect { treaty.call!(version: "1", params: {}) }
        .to raise_with_status(Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found")
        .caused_by(ActiveRecord::RecordNotFound, "No settings")
    end

    it "is an error of the contract if the block calls a method that does not exist" do
      treaty = define_treaty_with { deprecated { switched_off? } }

      expect { treaty.call!(version: "1", params: {}) }.to raise_with_status(
        Treaty::Exceptions::Definition, 500,
        "Unknown method 'switched_off?' in version 1. " \
        "Available methods: summary, deprecated, request, response, delegate_to"
      )
    end
  end
end
