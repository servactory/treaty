# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::OptionOrchestrator do
  describe "default and another option" do
    describe "transform, which does not get the default" do
      it_behaves_like "an option", :string,
                      { transform: ->(value:) { value.strip }, default: " draft ", required: false },
                      passes: { nil => " draft ", " a " => "a" }
    end

    describe "cast, which does not get the default" do
      it_behaves_like "an option", :string, { cast: :integer, default: -> { "7" }, required: false },
                      passes: { nil => "7", "" => "7", "42" => 42 }
    end

    describe "transform that returns nil" do
      it_behaves_like "an option", :string, { transform: ->(**) {}, default: "draft" },
                      passes: { "Hello" => "draft" }
    end

    describe "computed that returns nil" do
      it_behaves_like "an option", :string, { computed: ->(**) {}, default: "draft" }, passes: { "Hello" => "draft" }
    end

    describe "transform that returns an empty string" do
      it_behaves_like "an option", :string, { transform: ->(value:) { value.strip }, default: "draft" },
                      passes: { " " => "" }
    end
  end

  describe "required and another option" do
    describe "cast, with an empty string" do
      it_behaves_like "an option", :string, { required: { is: true, message: "Enter a number" }, cast: :integer },
                      rejects: [""], message: "Enter a number"
    end

    describe "in, with an empty string" do
      it_behaves_like "an option", :string, { required: true, in: %w[draft published] },
                      rejects: [""], message: "is required but was not provided or is empty"
    end

    describe "type, with an empty array in place of a string" do
      it_behaves_like "an option", :string, { required: true }, rejects: [[]], message: "must be a String, got Array"
    end

    describe "transform that returns nil" do
      it_behaves_like "an option", :string, { required: true, transform: ->(**) {} }, passes: { "Hello" => nil }
    end
  end

  describe "a check and transform, which gets the value after it" do
    it_behaves_like "an option", :string, { in: %w[draft], transform: ->(value:) { value.upcase } },
                    passes: { "draft" => "DRAFT" }
    it_behaves_like "an option", :string, { format: :email, transform: ->(value:) { value.strip } },
                    rejects: [" ann@example.com "]
  end

  describe "a check and cast, which gets the value after it" do
    it_behaves_like "an option", :string, { in: %w[10], cast: :integer }, passes: { "10" => 10 }, rejects: ["11"]
    it_behaves_like "an option", :string, { format: { is: :date, message: "Enter a date" }, cast: :date },
                    rejects: ["soon"], message: "Enter a date"
  end

  describe "type and format, with an array in place of a string" do
    it_behaves_like "an option", :string, { format: :email }, rejects: [["1"]], message: "must be a String, got Array"
  end

  describe "transform and cast, which gets what transform returned" do
    {
      "$42" => [->(value:) { value.delete("$") }, :integer, 42],
      "4.5" => [->(value:) { value.to_f }, :integer, 4],
      "0" => [->(value:) { value.to_i }, :boolean, false],
      "15.01.2025" => [->(value:) { Date.strptime(value, "%d.%m.%Y") }, :date, Date.new(2025, 1, 15)]
    }.each do |sent, (transform, to, received)|
      it_behaves_like "an option", :string, { transform:, cast: to }, passes: { sent => received }
    end

    it "is a wrong response for an object, whose methods are not called" do
      account = build_account { def to_i = raise("Called") }
      contract = build_contract(response: proc { string :field, transform: ->(**) { account }, cast: :integer })

      expect { contract.respond({ field: "Hello" }) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        "TestTreaty, version 1, response: Cast failed for attribute 'field' from 'string' to 'integer'. " \
        "ArgumentError (Cannot convert 'Account' to integer)"
      ).caused_by(ArgumentError, "Cannot convert 'Account' to integer")
    end

    it "rejects a value of a known class if there is no such conversion" do
      contract = build_contract(request: proc { string :field, transform: ->(**) { true }, cast: :date })

      expect { contract.request({ field: "Hello" }) }.to raise_with_status(
        Treaty::Exceptions::Validation, 422, "Cast failed for attribute 'field' from 'string' to 'date'"
      ).caused_by(ArgumentError, "Cannot convert 'TrueClass' to date")
    end
  end

  describe "computed and another option" do
    describe "in and as" do
      it_behaves_like "an option", :string, { computed: ->(**) { "archived" }, in: %w[draft], as: :title },
                      passes: { "draft" => "archived" }, as: :title
    end

    title = proc { string :title, :required, default: nil }
    slug = proc { string :slug, computed: ->(title:) { title.upcase } }

    { "after" => [title, slug], "before" => [slug, title] }.each do |place, fields|
      it "does not run if a required attribute without a value stands #{place} it" do
        contract = build_contract(request: proc { fields.each { |field| instance_eval(&field) } })

        expect(contract).to reject_request({})
          .with_message("Attribute 'title' is required but was not provided or is empty")
      end
    end

    it "sees the value and the name the client sent, before transform, cast and as" do
      contract = build_contract(
        request: proc do
          string :price, transform: ->(value:) { value.delete("$") }, cast: :integer, as: :amount
          string :source, computed: ->(price:) { price }
        end
      )

      expect(contract.request({ price: "$42" })).to eq(amount: 42, source: "$42")
    end
  end

  describe "a condition and" do
    it "default, which does not bring back an attribute that is left out" do
      contract = build_contract(
        request: proc do
          string :note
          string :status, default: "draft", if: ->(note:) { note == "Hello" }
        end
      )

      expect(%w[Hello Bye].map { |note| contract.request({ note: }) })
        .to eq([{ note: "Hello", status: "draft" }, { note: "Bye" }])
    end

    it "computed, whose lambda is not called for an attribute that is left out" do
      contract = build_contract(
        request: proc { string :summary, computed: ->(**) { raise "Called" }, if: ->(**) { false } }
      )

      expect(contract.request({})).to eq({})
    end

    it "cast of another attribute, whose value it sees before the conversion" do
      contract = build_contract(
        request: proc do
          string :page, cast: :integer
          string :title, if: ->(page:) { page == "5" }
        end
      )

      expect(contract.request({ page: "5", title: "Hello" })).to eq(page: 5, title: "Hello")
    end

    it "other attributes, which stay in the order of declaration" do
      contract = build_contract(
        request: proc do
          string :first, if: ->(**) { true }
          string :second
          string :third, computed: ->(**) { "computed" }
          string :fourth, default: "default"
        end
      )

      expect(contract.request({ second: "2", first: "1" }).to_a)
        .to eq([[:first, "1"], [:second, "2"], [:third, "computed"], [:fourth, "default"]])
    end
  end

  describe "written in any order" do
    it_behaves_like "an option", :string,
                    {
                      as: :amount, default: -> { 0 }, cast: :integer, transform: ->(value:) { value.delete("$") },
                      in: ["$42"], required: false
                    },
                    passes: { "$42" => 42, nil => 0 }, rejects: ["42"], as: :amount
  end
end
