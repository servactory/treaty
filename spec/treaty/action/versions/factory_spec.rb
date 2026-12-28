# frozen_string_literal: true

RSpec.describe Treaty::Action::Versions::Factory do
  let(:body) do
    proc do
      request { string :unused, :optional }
      response(200) { string :unused, :optional }
      delegate_to ->(**) { {} }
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
    end.to raise_definition(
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
    end.to raise_definition(
      "Unknown method 'reqest' in version 1. " \
      "Available methods: summary, deprecated, request, response, delegate_to"
    )
  end

  it "does not take the question of `puts` and `flatten` about `to_ary` for an unknown method" do
    version_body = body

    expect do
      define_treaty do
        version 1 do
          instance_eval(&version_body)
          [self].flatten
        end
      end
    end.not_to raise_error
  end

  describe "with an incorrect number" do
    {
      "v2" => 'String: "v2"',
      "" => 'String: ""',
      nil => "NilClass: nil",
      [1, nil] => "Array: [1, nil]"
    }.each do |number, shown|
      it "rejects #{number.inspect}" do
        version_body = body

        expect { define_treaty { version(number, &version_body) } }
          .to raise_definition("Version number is invalid, got #{shown}")
      end
    end
  end

  it "rejects an incorrect default" do
    version_body = body

    expect { define_treaty { version(1, default: nil, &version_body) } }.to raise_definition(
      "TestTreaty, version 1: Option 'default' must be true or false, or a lambda that returns one of them, " \
      "got: NilClass"
    )
  end

  describe "with an incorrect deprecated" do
    {
      'deprecated "yes"' => [proc { deprecated "yes" }, "String"],
      "deprecated without a condition" => [proc { deprecated }, "NilClass"]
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

  it "rejects a version without a response" do
    expect { define_treaty { version 1 } }.to raise_definition(
      "Response is not defined for version 1. Add `response 200 do ... end`, or `response 204` for an empty body"
    )
  end

  describe "with an incorrect status of the response" do
    {
      600 => "Integer: 600",
      "201" => 'String: "201"',
      foo: "Symbol: :foo"
    }.each do |status, shown|
      it "rejects #{status.inspect}" do
        expect { define_treaty { version(1) { response status } } }.to raise_definition(
          "Response status must be an Integer from 100 to 599 or a Symbol known to Rack, got #{shown}"
        )
      end
    end

    it "does not ask a model in its place about its columns" do
      model = stub_const("Account", Class.new { def self.inspect = raise("No connection") })

      expect { define_treaty { version(1) { response model } } }.to raise_definition(
        "Response status must be an Integer from 100 to 599 or a Symbol known to Rack, got Class: Account"
      )
    end
  end

  describe "with an incorrect service" do
    it "rejects a version without one and shows its number" do
      expect { define_treaty { version([1, 0, 0, :rc1]) { response 204 } } }
        .to raise_definition("Executor is not defined for version 1.0.0.rc1")
    end

    it "rejects an empty name" do
      expect { define_treaty_with_executor("") }.to raise_definition("Executor cannot be an empty string")
    end

    {
      "nil" => [nil, "NilClass"],
      "a hash with two services" => [{ String => :new, Array => :new }, "Hash"],
      "a hash whose method is not a symbol" => [{ String => "new" }, "Hash"],
      "a hash with a number" => [{ 5 => :call }, "Integer"]
    }.each do |title, (service, type)|
      it "rejects #{title}" do
        expect { define_treaty_with_executor(service) }.to raise_definition(
          "Invalid executor type: #{type}. Expected Proc, Class, Module, String, Symbol, " \
          "or a Hash with one service and its method name as a Symbol"
        )
      end
    end
  end

  describe "with a class of an object in the request" do
    it "rejects it and names its whole path, also if it comes from an entity or is an element", :aggregate_failures do
      type = stub_const("Account", Class.new)
      author = define_entity("AuthorEntity") { object(:account, type:) { string :id } }
      request = proc do
        object(:_self) { object(:post) { array(:comments) { object(:author) { use_entity author } } } }
      end

      expect { build_contract(request:) }.to raise_definition(
        "Option 'type' for attribute 'post.comments[].author.account' cannot be Account in a request, " \
        "which carries only hashes"
      )
      expect { build_contract(request: proc { array(:rows) { object(:_self, type:) { string :id } } }) }
        .to raise_definition(
          "Option 'type' for attribute 'rows[]' cannot be Account in a request, which carries only hashes"
        )
    end

    it "accepts classes that a hash can be", :aggregate_failures do
      [Hash, Enumerable, ActiveSupport::HashWithIndifferentAccess].each do |type|
        contract = build_contract(request: proc { object(:author, type:) { string :name } })
        params = { author: { name: "Ann" }.with_indifferent_access }

        expect(contract.request(params)).to eq(author: { name: "Ann" })
      end
    end
  end

  it "takes attributes from two responses with one status and answers with the first of its names" do
    treaty = define_treaty do
      version 1 do
        response(201) { string :id }
        response(:created) { string :title }
        delegate_to ->(**) { { id: "1", title: "Hello" } }
      end
    end

    expect(treaty.call!(version: "1", params: {}))
      .to have_attributes(data: { id: "1", title: "Hello" }, status: 201)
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

    let(:version) { treaty.send(:collection_of_versions).find { |factory| factory.version.to_s == "1" } }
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

    it "is found anew on every request", :aggregate_failures do
      switched_off = false
      treaty = define_treaty_with { deprecated { switched_off } }

      expect(treaty.call!(version: "1", params: {}).data).to eq(id: "1")
      switched_off = true
      expect { treaty.call!(version: "1", params: {}) }.to be_switched_off
    end

    it "is asked once, and only if the request names it or gets it by default", :aggregate_failures do
      called = []
      treaty = define_treaty do
        [1, 2].each do |number|
          version number, default: number == 2 do
            deprecated do
              called << number
              false
            end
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

    it "is named as in the contract" do
      treaty = define_treaty_with("2.0.0") { deprecated true }

      expect { treaty.call!(version: "2", params: {}) }.to be_switched_off("2.0.0")
    end

    it "is an error of the application if the lambda fails" do
      treaty = define_treaty_with(2) { deprecated { raise "No connection" } }

      expect { treaty.call!(version: "2", params: {}) }.to raise_with_status(
        Treaty::Exceptions::Execution, 500, "Option 'deprecated' of version 2 raised RuntimeError (No connection)"
      ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
    end

    it "is an error of the contract if the block calls a method that does not exist" do
      treaty = define_treaty_with { deprecated { switched_off? } }

      expect { treaty.call!(version: "1", params: {}) }.to raise_definition(
        "Unknown method 'switched_off?' in version 1. " \
        "Available methods: summary, deprecated, request, response, delegate_to"
      )
    end
  end
end
