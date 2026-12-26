# frozen_string_literal: true

RSpec.describe "Nesting" do
  let(:too_deep) { raise_declaration_error("Nesting level 6 exceeds maximum allowed level of 5") }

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
        .to raise_declaration_error("Nesting level 5 exceeds maximum allowed level of 4")
    end
  end
end
