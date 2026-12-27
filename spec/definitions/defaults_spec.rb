# frozen_string_literal: true

RSpec.describe "Declaration of default" do # rubocop:disable RSpec/DescribeClass
  def be_wrong(text)
    raise_with_status(Treaty::Exceptions::Definition, 500, text)
  end

  describe "with a constant of another type" do
    TypeCatalog.types.each do |type|
      TypeCatalog.fetch(type).invalid.each do |value|
        it "is an error for #{type} and #{value.inspect}" do
          block = TypeCatalog.fetch(type).block

          expect { build_contract(request: proc { attribute(:field, type, default: value, &block) }) }.to be_wrong(
            "Option 'default' for attribute 'field' must be a value of type '#{type}'. Got: #{value.class}"
          )
        end
      end
    end

    it "is an error on any level and in the full form", :aggregate_failures do
      expect { build_contract(response: proc { object(:filter) { integer :page, default: { is: "1" } } }) }
        .to be_wrong("Option 'default' for attribute 'filter.page' must be a value of type 'integer'. Got: String")
      expect { define_entity { array(:rows) { integer :page, default: "1" } } }
        .to be_wrong("Option 'default' for attribute 'rows[].page' must be a value of type 'integer'. Got: String")
    end

    it "is an error for an object that is not of the class from type", :aggregate_failures do
      stub_const("Account", Struct.new(:title))

      expect { build_contract(response: proc { object(:post, type: Account, default: {}) { string :title } }) }
        .to be_wrong("Option 'default' for attribute 'post' must be a value of type 'Account'. Got: Hash")
      expect { build_contract(request: proc { object :meta, type: Hash, default: Account.new }) }
        .to be_wrong("Option 'default' for attribute 'meta' must be a value of type 'Hash'. Got: Account")
    end

    { :none => "Symbol", 1.5 => "Float", String => "Class", Kernel => "Module" }.each do |value, shown|
      it "is an error for an object and #{value.inspect}, which has no fields", :aggregate_failures do
        side = proc { object(:post, default: value) { string :title } }
        text = "Option 'default' for attribute 'post' must be a value of type 'object'. Got: #{shown}"

        expect { build_contract(request: side) }.to be_wrong(text)
        expect { build_contract(response: side) }.to be_wrong(text)
      end
    end

    it "calls any hash a Hash" do
      expect { build_contract(request: proc { string :title, default: {}.with_indifferent_access }) }
        .to be_wrong("Option 'default' for attribute 'title' must be a value of type 'string'. Got: Hash")
    end
  end

  describe "with a constant next to cast" do
    it "is an error if it has the type before the cast", :aggregate_failures do
      expect { build_contract(request: proc { string :page, cast: :integer, default: "1" }) }.to be_wrong(
        "Option 'default' for attribute 'page' must be a value of type 'integer', the target of 'cast'. Got: String"
      )
      expect { build_contract(response: proc { object(:post) { date :day, cast: :string, default: Date.new(2025) } }) }
        .to be_wrong(
          "Option 'default' for attribute 'post.day' must be a value of type 'string', the target of 'cast'. Got: Date"
        )
    end

    it "is an error next to transform as well: cast runs after it" do
      declaration = proc { string :page, transform: ->(value:) { value.strip }, cast: :integer, default: "1" }

      expect { build_contract(request: declaration) }.to be_wrong(
        "Option 'default' for attribute 'page' must be a value of type 'integer', the target of 'cast'. Got: String"
      )
    end

    it "is not compared with in and format, which check the value before the cast" do
      contract = build_contract(
        request: proc do
          string :page, :optional, cast: :integer, in: %w[10 20], default: 30
          string :day, :optional, cast: :date, format: :date, default: Date.new(2025, 1, 15)
        end
      )

      expect(contract.request({ page: nil, day: nil })).to eq(page: 30, day: Date.new(2025, 1, 15))
    end
  end

  describe "with a constant that the attribute itself would reject" do
    it "is an error if it is not in the list", :aggregate_failures do
      expect { build_contract(request: proc { string :status, in: %w[draft published], default: "x" }) }
        .to be_wrong("Option 'default' for attribute 'status' must be one of: draft, published. Got: 'x'")
      expect { build_contract(request: proc { array(:ids, in: [[1, 2]], default: [1]) { integer :_self } }) }
        .to be_wrong("Option 'default' for attribute 'ids' must be one of: [1, 2]. Got: '[1]'")
    end

    it "is an error if it has another format" do
      expect { build_contract(request: proc { object(:author) { string :email, format: :email, default: "nobody" } }) }
        .to be_wrong("Option 'default' for attribute 'author.email' has invalid email format. Got: 'nobody'")
    end

    it "shows bytes of another format next to a name that is not ASCII" do
      expect { build_contract(request: proc { string :"адрес почты", format: :email, default: "\xFF\xFE".b }) }
        .to be_wrong("Option 'default' for attribute 'адрес почты' has invalid email format. Got: '\uFFFD\uFFFD'")
    end

    it "names the type before the list and the list before the format", :aggregate_failures do
      options = { in: %w[ann@example.com], format: :email }

      expect { build_contract(request: proc { string :email, default: 1, **options }) }
        .to be_wrong("Option 'default' for attribute 'email' must be a value of type 'string'. Got: Integer")
      expect { build_contract(request: proc { string :email, default: "nobody", **options }) }
        .to be_wrong("Option 'default' for attribute 'email' must be one of: ann@example.com. Got: 'nobody'")
    end

    it "allows an empty string next to format, which does not check it" do
      contract = build_contract(request: proc { string :email, :optional, format: :email, default: "" })

      expect(contract.request({ email: nil })).to eq(email: "")
    end
  end

  describe "with a constant that suits the attribute" do
    TypeCatalog.types.each do |type|
      TypeCatalog.fetch(type).valid.each do |value|
        it "is allowed for #{type} and #{value.inspect}" do
          block = TypeCatalog.fetch(type).block
          contract = build_contract(request: proc { attribute(:field, type, :optional, default: value, &block) })

          expect(contract.request({ field: nil })).to eq(field: value)
        end
      end
    end

    it "allows a model and a collection, which a response accepts" do
      post = Struct.new(:title).new("Hello")
      tags = Class.new { def to_ary = %w[ruby] }.new
      contract = build_contract(
        response: proc do
          object(:post, default: post) { string :title }
          array(:tags, default: tags) { string :_self }
        end
      )

      expect(contract.respond({})).to eq(post: { title: "Hello" }, tags: %w[ruby])
    end
  end

  it "allows nil next to in, format and cast" do
    contract = build_contract(
      request: proc do
        string :status, :optional, in: %w[draft], default: nil
        string :email, :optional, format: :email, default: nil
        string :page, :optional, cast: :integer, default: nil
      end
    )

    expect(contract.request({})).to eq(status: nil, email: nil, page: nil)
  end

  it "does not check what a lambda is going to return" do
    contract = build_contract(request: proc { string :status, :optional, in: %w[draft], default: -> { 1 } })

    expect(contract.request({})).to eq(status: 1)
  end

  it "does not call a lambda until a request comes", :aggregate_failures do
    calls = 0
    contract = build_contract(
      request: proc { integer :page, :optional, default: -> { calls += 1 } }
    )

    expect(calls).to eq(0)
    expect(contract.request({ page: nil })).to eq(page: 1)
  end

  it "allows a constant of another type next to transform" do
    contract = build_contract(
      request: proc { string :tags, :optional, transform: ->(value:) { value.split(",") }, default: %w[ruby] }
    )

    expect([{ tags: "ruby,rails" }, { tags: nil }].map { |params| contract.request(params) })
      .to eq([{ tags: %w[ruby rails] }, { tags: %w[ruby] }])
  end
end
