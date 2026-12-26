# frozen_string_literal: true

RSpec.describe "Declaration with a wrong entity" do # rubocop:disable RSpec/DescribeClass
  # What is not an entity, and how the text shows it.
  wrong = {
    "another class" => [String, "Class: String"],
    "the base class" => [Treaty::Entity::Base, "Class: Treaty::Entity::Base"],
    "a name of a class" => ["PostEntity", "String: PostEntity"],
    "an empty string" => ["", "String: "],
    "an empty array" => [[], "Array: []"],
    "false" => [false, "FalseClass: false"],
    "a module" => [Comparable, "Module: Comparable"]
  }.freeze

  def be_wrong(text)
    raise_with_status(Treaty::Exceptions::Definition, 500, text)
  end

  wrong.each do |title, (value, shown)|
    describe title do
      it "is an error in use_entity of an object" do
        expect { build_contract(request: proc { object(:post) { use_entity value } }) }
          .to be_wrong("use_entity expects a Treaty::Entity::Base subclass, got #{shown}")
      end

      it "is an error in use_entity of an entity" do
        expect { define_entity { use_entity value } }
          .to be_wrong("use_entity expects a Treaty::Entity::Base subclass, got #{shown}")
      end

      it "is an error in a request", :aggregate_failures do
        text = "Request expects a Treaty::Entity::Base subclass, got #{shown}"

        expect { define_treaty { version(1) { request value } } }.to be_wrong(text)
        expect { build_contract(request: proc { use_entity value }) }.to be_wrong(text)
      end

      it "is an error in a response", :aggregate_failures do
        text = "Response expects a Treaty::Entity::Base subclass, got #{shown}"

        expect { define_treaty { version(1) { response 200, value } } }.to be_wrong(text)
        expect { build_contract(response: proc { use_entity value }) }.to be_wrong(text)
      end
    end
  end

  it "does not call an object that responds to call" do
    callable = Class.new do
      def call(*) = raise("called")
      def to_s = "callable"
    end
    stub_const("Callable", callable)

    expect { define_entity { use_entity callable.new } }
      .to be_wrong("use_entity expects a Treaty::Entity::Base subclass, got Callable: callable")
  end
end
