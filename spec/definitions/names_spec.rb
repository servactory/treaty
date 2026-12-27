# frozen_string_literal: true

RSpec.describe "Declaration of names" do # rubocop:disable RSpec/DescribeClass
  describe "attribute with a type as an argument" do
    TypeCatalog.types.each do |type|
      it "declares #{type} in the root and in an object" do
        block = TypeCatalog.fetch(type).block
        value = TypeCatalog.fetch(type).valid.first
        contract = build_contract(
          request: proc do
            attribute(:field, type, &block)
            object(:post) { attribute(:field, type, &block) }
          end
        )
        params = { field: value, post: { field: value } }

        expect(contract.request(params)).to eq(params)
      end
    end
  end

  def be_wrong(text)
    raise_with_status(Treaty::Exceptions::Definition, 500, text)
  end

  places = {
    "a request" => ->(spec, block) { spec.build_contract(request: block) },
    "a response" => ->(spec, block) { spec.build_contract(response: block) },
    "an entity" => ->(spec, block) { spec.define_entity(&block) }
  }

  describe "a name that is not a Symbol" do
    { "title" => 'String: "title"', nil => "NilClass: nil", 1 => "Integer: 1" }.each do |name, shown|
      places.each do |place, declare|
        it "is an error in #{place}: #{name.inspect}", :aggregate_failures do
          text = "Attribute name must be a Symbol, got #{shown}"

          expect { declare.call(self, proc { string name }) }.to be_wrong(text)
          expect { declare.call(self, proc { array(:rows) { attribute(name, :object) { string :id } } }) }
            .to be_wrong(text)
        end
      end
    end
  end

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
      places.each do |place, declare|
        it "is an error in #{place} #{title}", :aggregate_failures do
          location = "#{__FILE__}:#{fields.source_location.last + 1}"

          expect { declare.call(self, fields) }.to be_wrong("Attribute 'title' is already declared at #{location}")
          expect { declare.call(self, proc { array(:rows) { object(:post, &fields) } }) }
            .to be_wrong("Attribute 'rows[].post.title' is already declared at #{location}")
        end
      end
    end

    it "is an error on one line as well: in a block, in a request and in a response", :aggregate_failures do
      fields = proc { 2.times { string :title } }
      location = "#{__FILE__}:#{__LINE__ - 1}"

      expect { build_contract(request: fields) }.to be_wrong("Attribute 'title' is already declared at #{location}")
      expect { build_contract(response: fields) }.to be_wrong("Attribute 'title' is already declared at #{location}")
      expect { define_entity { object(:post, &fields) } }
        .to be_wrong("Attribute 'post.title' is already declared at #{location}")
    end

    it "is an error at the line of the application if `Kernel#tap` declares the attribute" do
      fields = proc do
        declare = method(:string)
        2.times { :title.tap(&declare) }
      end
      location = "#{__FILE__}:#{__LINE__ - 2}"

      expect { build_contract(request: fields) }.to be_wrong("Attribute 'title' is already declared at #{location}")
    end

    it "is an error if one of them comes from an entity", :aggregate_failures do
      entity = define_entity("PostEntity") { object(:post) { string :title } }
      text = "Attribute 'post' is already declared at #{__FILE__}:#{__LINE__ - 1}"
      own = proc { object(:post) { string :slug } }

      expect { define_treaty { version(1) { request(entity, &own) } } }.to be_wrong(text)
      expect { define_treaty { version(1) { response(200, entity, &own) } } }.to be_wrong(text)
      expect { define_treaty { version(1) { 2.times { request entity } } } }.to be_wrong(text)
      expect do
        define_entity do
          use_entity entity
          instance_eval(&own)
        end
      end.to be_wrong(text)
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
      places.each do |place, declare|
        it "is an error in #{place} for #{title}", :aggregate_failures do
          expect { declare.call(self, fields) }.to be_wrong(taken(other, attribute, name))
          expect { declare.call(self, proc { array(:rows) { object(:post, &fields) } }) }
            .to be_wrong(taken("rows[].post.#{other}", "rows[].post.#{attribute}", name))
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

  describe "unknown method" do
    # Ruby 3.3 opens the quote with a backtick.
    def be_unknown(name, receiver)
      raise_error(NoMethodError, /\Aundefined method [`']#{name}' for #{receiver}\z/)
    end

    side = "an instance of Treaty::Action"

    {
      "in the root of a request" =>
        ["#{side}::Request::Factory", ->(spec, block) { spec.build_contract(request: block) }],
      "in the root of a response" =>
        ["#{side}::Response::Factory", ->(spec, block) { spec.build_contract(response: block) }],
      "in the root of an entity" =>
        ["class PostEntity", ->(spec, block) { spec.define_entity("PostEntity", &block) }],
      "in an object" =>
        ["an instance of Treaty::Entity::Attribute::Builder",
         ->(spec, block) { spec.build_contract(request: proc { object(:post, &block) }) }]
    }.each do |place, (receiver, declare)|
      it "is an error of Ruby with a suggestion #{place}", :aggregate_failures do
        expect { declare.call(self, proc { strng :title }) }.to be_unknown("strng", receiver) { |error|
          expect(error.detailed_message(highlight: false)).to include("Did you mean?  string")
        }
      end
    end

    { "find" => [1], "call" => [{ params: {} }], "where" => [:title] }.each do |name, arguments|
      it "#{name} does not declare an attribute of an entity", :aggregate_failures do
        entity = define_entity("PostEntity") { string :title }

        expect { entity.public_send(name, *arguments) }.to be_unknown(name, "class PostEntity")
        expect(entity.info.attributes.keys).to eq(%i[title])
      end
    end

    it "has no answer in respond_to?" do
      entity = define_entity("PostEntity") { string :title }

      expect([entity.respond_to?(:string), entity.respond_to?(:strng)]).to eq([true, false])
    end
  end
end
