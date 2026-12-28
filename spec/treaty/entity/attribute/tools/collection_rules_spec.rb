# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Tools::CollectionRules do
  describe "a name declared twice" do
    ContractHelper::PLACES.each do |place, declare|
      it "is an error in #{place}, even with conditions and other result names", :aggregate_failures do
        fields = proc do
          string :title, as: :a, if: ->(**) { true }
          integer :title, as: :b, unless: ->(**) { true }
        end
        location = "#{__FILE__}:#{fields.source_location.last + 1}"

        expect { declare.call(self, fields) }
          .to raise_definition("Attribute 'title' is already declared at #{location}")
        expect { declare.call(self, proc { array(:rows) { object(:post, &fields) } }) }
          .to raise_definition("Attribute 'rows[].post.title' is already declared at #{location}")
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
  end

  it "allows one result name for attributes of two groups with conditions" do
    declaration = proc do
      object(:_self, if: ->(**) { true }) { string :title }
      object(:_self, unless: ->(**) { true }) { string :title }
    end

    expect { build_contract(request: declaration) }.not_to raise_error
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
      "one attribute in two groups" => [%i[title title title], proc do
        object(:_self) { string :title }
        object(:_self) { string :title }
      end],
      "two attributes of one group with a condition" => [%i[title login name], proc do
        object :_self, if: call do
          string :title, as: :name
          string :login, as: :name
        end
      end]
    }.each do |title, ((other, attribute, name), fields)|
      it "is an error for #{title}", :aggregate_failures do
        expect { build_contract(request: fields) }.to raise_definition(taken(other, attribute, name))
        expect { define_entity { array(:rows) { object(:post, &fields) } } }
          .to raise_definition(taken("rows[].post.#{other}", "rows[].post.#{attribute}", name))
      end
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
      "a value and an attribute" => proc do
        string :_self
        string :title
      end,
      "an attribute and an object" => proc do
        string :title
        object(:_self) { string :slug }
      end
    }.each do |title, block|
      it "is an error with #{title}" do
        expect { build_contract(request: proc { object(:post) { array(:tags, &block) } }) }
          .to raise_definition("Attribute 'post.tags' must declare either one _self or named fields, not both")
      end
    end
  end

  describe "a group with an option" do
    it "is an error that names the options a group can have" do
      expect { build_contract(request: proc { object(:post) { object(:_self, as: :a, default: {}) { string :b } } }) }
        .to raise_definition(
          "Unsupported options for 'post._self': as, default. Supported options: required, if, unless"
        )
    end

    it "is an error with a message for required, which a group never uses" do
      group = proc { object(:_self, required: { is: false, message: "Own text" }) { string :title } }

      expect { build_contract(request: group) }
        .to raise_definition("Unknown keys in option 'required' for attribute '_self': message. Known keys: is")
    end
  end

  describe "an array whose element has an option" do
    it "is an error that names the options an element can have" do
      expect { build_contract(request: proc { array(:tags) { string :_self, as: :value, if: ->(**) { true } } }) }
        .to raise_definition(
          "Unsupported options for 'tags[]': as, if. " \
          "Supported options: type, required, inclusion, format, transform, cast, computed, default"
        )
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

  describe "nesting" do
    let(:too_deep) { raise_definition("Nesting level 6 exceeds maximum allowed level of 5") }

    let(:five_objects) do
      proc { object(:a) { object(:b) { object(:c) { object(:d) { object(:e) { string :title } } } } } }
    end

    let(:six_objects) do
      proc { object(:a) { object(:b) { object(:c) { object(:d) { object(:e) { object(:f) { string :title } } } } } } }
    end

    it "is allowed up to five levels" do
      data = { a: { b: { c: { d: { e: { title: "Hello" } } } } } }

      expect(build_contract(request: five_objects).request(data)).to eq(data)
    end

    it "is an error with six levels, also in an entity and through one", :aggregate_failures do
      entity = define_entity { object(:e) { array(:f) { string :_self } } }
      request = proc { array(:a) { array(:b) { array(:c) { object(:d) { use_entity entity } } } } }

      expect { define_entity(&six_objects) }.to too_deep
      expect { build_contract(request:) }.to too_deep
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

      it "is an error above a lower limit" do
        limit_to(4)

        expect { build_contract(request: five_objects) }
          .to raise_definition("Nesting level 5 exceeds maximum allowed level of 4")
      end
    end
  end
end
