# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Tools::CollectionRules do
  describe "a name declared twice" do
    call = ->(**) { true }

    {
      "with other options" => proc do
        string :title
        integer :title, :optional
      end,
      "in exactly the same way" => proc do
        string :title
        string :title
      end,
      "with a condition on both" => proc do
        string :title, if: call
        string :title, unless: call
      end,
      "with other result names" => proc do
        string :title, as: :a
        string :title, as: :b
      end
    }.each do |title, fields|
      ContractHelper::PLACES.each do |place, declare|
        it "is an error in #{place} #{title}", :aggregate_failures do
          location = "#{__FILE__}:#{fields.source_location.last + 1}"

          expect { declare.call(self, fields) }
            .to raise_definition("Attribute 'title' is already declared at #{location}")
          expect { declare.call(self, proc { array(:rows) { object(:post, &fields) } }) }
            .to raise_definition("Attribute 'rows[].post.title' is already declared at #{location}")
        end
      end
    end

    it "is an error on one line as well: in a block, in a request and in a response", :aggregate_failures do
      fields = proc { 2.times { string :title } }
      location = "#{__FILE__}:#{__LINE__ - 1}"

      expect { build_contract(request: fields) }
        .to raise_definition("Attribute 'title' is already declared at #{location}")
      expect { build_contract(response: fields) }
        .to raise_definition("Attribute 'title' is already declared at #{location}")
      expect { define_entity { object(:post, &fields) } }
        .to raise_definition("Attribute 'post.title' is already declared at #{location}")
    end

    it "is an error at the line of the application if `Kernel#tap` declares the attribute" do
      fields = proc do
        declare = method(:string)
        2.times { :title.tap(&declare) }
      end
      location = "#{__FILE__}:#{__LINE__ - 2}"

      expect { build_contract(request: fields) }
        .to raise_definition("Attribute 'title' is already declared at #{location}")
    end

    it "is an error if one of them comes from an entity", :aggregate_failures do
      entity = define_entity("PostEntity") { object(:post) { string :title } }
      text = "Attribute 'post' is already declared at #{__FILE__}:#{__LINE__ - 1}"
      own = proc { object(:post) { string :slug } }

      expect { define_treaty { version(1) { request(entity, &own) } } }.to raise_definition(text)
      expect { define_treaty { version(1) { response(200, entity, &own) } } }.to raise_definition(text)
      expect { define_treaty { version(1) { 2.times { request entity } } } }.to raise_definition(text)
      expect do
        define_entity do
          use_entity entity
          instance_eval(&own)
        end
      end.to raise_definition(text)
    end

    it "is allowed on different levels" do
      declaration = proc do
        string :title
        object(:post) { string :title }
        array(:posts) { string :title }
      end

      expect { build_contract(request: declaration, response: declaration) }.not_to raise_error
    end
  end

  %i[request response].each do |side|
    describe "one result name in a #{side}" do
      it "is allowed for two attributes with conditions" do
        declaration = proc do
          string :title, :optional, as: :name, if: ->(**) { true }
          string :login, :optional, as: :name, unless: ->(**) { true }
        end

        expect { build_contract(side => declaration) }.not_to raise_error
      end

      it "is allowed for attributes of two groups with conditions" do
        declaration = proc do
          object(:_self, if: ->(**) { true }) { string :title, as: :name }
          object(:_self, unless: ->(**) { true }) { string :login, as: :name }
        end

        expect { build_contract(side => declaration) }.not_to raise_error
      end

      it "is allowed for one attribute in two groups with conditions" do
        declaration = proc do
          object(:_self, if: ->(**) { true }) { string :title }
          object(:_self, unless: ->(**) { true }) { string :title }
        end

        expect { build_contract(side => declaration) }.not_to raise_error
      end
    end
  end

  describe "one result name without a condition on each attribute" do
    call = ->(**) { true }

    def taken(other, attribute, name)
      "Attributes '#{other}' and '#{attribute}' have the same result name '#{name}'. " \
        "Two attributes can share a name only if each has 'if' or 'unless'"
    end

    {
      "two attributes" => [%i[title login name], proc do
        string :title, as: :name
        string :login, as: :name
      end],
      "an attribute with a condition and one without" => [%i[title login name], proc do
        string :title, as: :name, if: call
        string :login, as: :name
      end],
      "an attribute without a condition and one with it" => [%i[title login name], proc do
        string :title, as: :name
        string :login, as: :name, unless: call
      end],
      "an attribute that takes the name of another one" => [%i[name login name], proc do
        string :name
        string :login, as: :name
      end],
      "an attribute and one of a group" => [%i[title login name], proc do
        string :title, as: :name
        object(:_self) { string :login, as: :name }
      end],
      "one of a group and an attribute with a condition" => [%i[title login name], proc do
        object(:_self) { object(:_self) { string :title, as: :name } }
        string :login, as: :name, if: call
      end],
      "attributes of two groups" => [%i[title login name], proc do
        object(:_self) { string :title, as: :name }
        object(:_self) { string :login, as: :name }
      end],
      "one attribute in two groups" => [%i[title title title], proc do
        object(:_self) { string :title }
        object(:_self) { string :title }
      end],
      "one attribute in two groups, one of them with a condition" => [%i[title title title], proc do
        object(:_self, if: call) { string :title }
        object(:_self) { string :title }
      end],
      "two attributes of one group with a condition" => [%i[title login name], proc do
        object :_self, if: call do
          string :title, as: :name
          string :login, as: :name
        end
      end]
    }.each do |title, ((other, attribute, name), fields)|
      ContractHelper::PLACES.each do |place, declare|
        it "is an error in #{place} for #{title}", :aggregate_failures do
          expect { declare.call(self, fields) }.to raise_definition(taken(other, attribute, name))
          expect { declare.call(self, proc { array(:rows) { object(:post, &fields) } }) }
            .to raise_definition(taken("rows[].post.#{other}", "rows[].post.#{attribute}", name))
        end
      end
    end

    it "is allowed if one condition is on the attribute and the other on its group" do
      declaration = proc do
        string :title, as: :name, if: ->(**) { true }
        object(:_self, unless: ->(**) { true }) { string :login, as: :name }
      end

      expect { build_contract(request: declaration, response: declaration) }.not_to raise_error
    end

    it "is allowed for attributes that swap their names" do
      declaration = proc do
        string :title, as: :name
        string :name, as: :title
      end

      expect(build_contract(request: declaration).request({ title: "a", name: "b" })).to eq(name: "a", title: "b")
    end
  end

  describe "an array with several elements" do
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

        expect { build_contract(request: proc { array(:tags, &block) }) }
          .to raise_definition("Attribute 'tags' #{text}")
        expect { build_contract(response: proc { object(:post) { array(:tags, &block) } }) }
          .to raise_definition("Attribute 'post.tags' #{text}")
        expect { define_entity { array(:rows) { array(:_self, &block) } } }
          .to raise_definition("Attribute 'rows[]' #{text}")
      end
    end
  end

  describe "a group with an option" do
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

        expect { build_contract(request: group) }.to raise_definition("Unsupported options for '_self': #{text}")
        expect { build_contract(response: proc { object(:post, &group) }) }
          .to raise_definition("Unsupported options for 'post._self': #{text}")
        expect { define_entity(&group) }.to raise_definition("Unsupported options for '_self': #{text}")
      end
    end

    it "is an error with a message for required, which a group never uses", :aggregate_failures do
      text = "message. Known keys: is"

      [true, false].each do |required|
        group = proc { object(:_self, required: { is: required, message: "Own text" }) { string :title } }

        expect { build_contract(request: group) }
          .to raise_definition("Unknown keys in option 'required' for attribute '_self': #{text}")
        expect { build_contract(response: proc { object(:post, &group) }) }
          .to raise_definition("Unknown keys in option 'required' for attribute 'post._self': #{text}")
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

  describe "an array whose element has an option" do
    call = ->(**) { true }

    { { as: :value } => "as", { if: call } => "if", { unless: call } => "unless" }.each do |options, unsupported|
      it "is an error with #{unsupported}", :aggregate_failures do
        text = "#{unsupported}. " \
               "Supported options: type, required, inclusion, format, transform, cast, computed, default"
        entity = define_entity("ValueEntity") { string :_self, **options }

        expect { build_contract(request: proc { array(:tags) { string :_self, **options } }) }
          .to raise_definition("Unsupported options for 'tags[]': #{text}")
        expect { build_contract(response: proc { array(:rows) { object(:_self, **options) { string :title } } }) }
          .to raise_definition("Unsupported options for 'rows[]': #{text}")
        expect { build_contract(request: proc { object(:post) { array(:rows) { use_entity entity } } }) }
          .to raise_definition("Unsupported options for 'post.rows[]': #{text}")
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

  describe "nesting" do
    let(:too_deep) { raise_definition("Nesting level 6 exceeds maximum allowed level of 5") }

    let(:five_objects) do
      proc { object(:a) { object(:b) { object(:c) { object(:d) { object(:e) { string :title } } } } } }
    end
    let(:six_objects) do
      proc { object(:a) { object(:b) { object(:c) { object(:d) { object(:e) { object(:f) { string :title } } } } } } }
    end

    describe "of five levels" do
      let(:data) { { a: { b: { c: { d: { e: { title: "Hello" } } } } } } }

      it "is allowed in a request" do
        expect(build_contract(request: five_objects).request(data)).to eq(data)
      end

      it "is allowed in a response" do
        expect(build_contract(response: five_objects).respond(data)).to eq(data)
      end

      it "is allowed through arrays" do
        contract = build_contract(
          request: proc do
            array(:a) { array(:_self) { array(:_self) { array(:_self) { array(:_self) { string :_self } } } } }
          end
        )

        expect(contract.request({ a: [[[[["Hello"]]]]] })).to eq(a: [[[[["Hello"]]]]])
      end

      it "is allowed through an entity" do
        entity = define_entity { object(:c) { object(:d) { object(:e) { string :title } } } }
        contract = build_contract(request: proc { object(:a) { object(:b) { use_entity entity } } })

        expect(contract.request(data)).to eq(data)
      end
    end

    describe "of six levels" do
      it "is an error in a request" do
        expect { build_contract(request: six_objects) }.to too_deep
      end

      it "is an error in a response" do
        expect { build_contract(response: six_objects) }.to too_deep
      end

      it "is an error in an entity" do
        expect { define_entity(&six_objects) }.to too_deep
      end

      it "is an error through arrays" do
        request = proc do
          array(:a) { array(:b) { array(:c) { array(:d) { array(:e) { array(:f) { string :_self } } } } } }
        end

        expect { build_contract(request:) }.to too_deep
      end

      it "is an error through an entity" do
        entity = define_entity { object(:d) { object(:e) { object(:f) { string :title } } } }

        expect { build_contract(request: proc { object(:a) { object(:b) { object(:c) { use_entity entity } } } }) }
          .to too_deep
      end
    end

    describe "with another attribute_nesting_level" do
      around do |example|
        level = Treaty::Engine.config.treaty.attribute_nesting_level
        example.run
      ensure
        Treaty::Engine.configure { |config| config.attribute_nesting_level = level }
      end

      def limit_to(level)
        Treaty::Engine.configure { |config| config.attribute_nesting_level = level }
      end

      it "is allowed up to a higher limit" do
        limit_to(6)
        data = { a: { b: { c: { d: { e: { f: { title: "Hello" } } } } } } }

        expect(build_contract(request: six_objects).request(data)).to eq(data)
      end

      it "is an error above a lower limit" do
        limit_to(4)

        expect { build_contract(request: five_objects) }
          .to raise_definition("Nesting level 5 exceeds maximum allowed level of 4")
      end
    end
  end
end
