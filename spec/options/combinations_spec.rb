# frozen_string_literal: true

RSpec.describe "Options together" do # rubocop:disable RSpec/DescribeClass
  describe "default and another option" do
    describe "transform, which does not get the default" do
      it_behaves_like "an option on every level", :string,
                      { transform: ->(value:) { value.strip }, default: " draft ", required: false },
                      passes: { nil => " draft ", " a " => "a" }
      it_behaves_like "an option on every level", :string,
                      { transform: ->(value:) { value.strip }, default: " draft ", required: false },
                      passes: { LevelCatalog::ABSENT => " draft " }, levels: LevelCatalog.names - [:self]
    end

    describe "cast, which does not get the default" do
      it_behaves_like "an option on every level", :date, { cast: :string, default: "not set", required: false },
                      passes: { nil => "not set", Date.new(2025, 1, 15) => "2025-01-15" }
      it_behaves_like "an option on every level", :date, { cast: :string, default: "not set", required: false },
                      passes: { LevelCatalog::ABSENT => "not set" }, levels: LevelCatalog.names - [:self]
    end

    describe "cast, with an empty string" do
      it_behaves_like "an option on every level", :string, { cast: :integer, default: 1, required: false },
                      passes: { "" => 1 }
    end

    describe "transform that returns nil" do
      it_behaves_like "an option on every level", :string,
                      { transform: ->(**) {}, default: "draft", required: false }, passes: { "Hello" => "draft" }
    end

    describe "computed that returns nil" do
      it_behaves_like "an option on every level", :string,
                      { computed: ->(**) {}, default: "draft", required: false }, passes: { "Hello" => "draft" }
    end

    describe "transform that returns an empty string" do
      it_behaves_like "an option on every level", :string,
                      { transform: ->(value:) { value.strip }, default: "draft", required: false },
                      passes: { " " => "" }
    end
  end

  describe "required and another option" do
    describe "cast, with an empty string" do
      it_behaves_like "an option on every level", :string,
                      { required: { is: true, message: "Enter a number" }, cast: :integer },
                      passes: { "42" => 42 }, rejects: [""], message: "Enter a number"
      it_behaves_like "an option on every level", :string, { required: false, cast: :integer }, passes: { "" => nil }
    end

    describe "transform that returns nil" do
      it_behaves_like "an option on every level", :string, { required: true, transform: ->(**) {} },
                      passes: { "Hello" => nil }
    end

    describe "a required attribute in the block, with an empty object" do
      let(:declaration) { proc { object(:post, :required) { string :title, :required } } }

      it "rejects the request because of the object" do
        expect(build_contract(request: declaration)).to reject_request({ post: {} }).naming(:post)
      end

      it "rejects the response because of the object" do
        expect(build_contract(response: declaration)).to reject_response({ post: {} }).naming(:post)
      end
    end
  end

  describe "in and another option" do
    describe "transform, which gets the value after the check" do
      it_behaves_like "an option on every level", :string,
                      { in: %w[draft], transform: ->(value:) { value.strip.downcase } },
                      passes: { "draft" => "draft" }, rejects: [" Draft "]
      it_behaves_like "an option on every level", :string,
                      { in: %w[draft], transform: ->(value:) { value.upcase } }, passes: { "draft" => "DRAFT" }
    end

    describe "cast, which gets the value after the check" do
      it_behaves_like "an option on every level", :string, { in: %w[10], cast: :integer },
                      passes: { "10" => 10 }, rejects: ["11"]
      it_behaves_like "an option on every level", :string, { in: %w[10], cast: :integer, required: false },
                      passes: { "" => nil }, levels: %i[root]
    end
  end

  describe "format and another option" do
    describe "transform, which gets the value after the check" do
      it_behaves_like "an option on every level", :string,
                      { format: :email, transform: ->(value:) { value.strip } },
                      passes: { "ann@example.com" => "ann@example.com" }, rejects: [" ann@example.com "]
    end

    describe "cast, which gets the value after the check" do
      it_behaves_like "an option on every level", :string,
                      { format: { is: :date, message: "Enter a date" }, cast: :date },
                      passes: { "2025-01-15" => Date.new(2025, 1, 15) }, rejects: ["soon"],
                      message: "Enter a date"
    end
  end

  describe "type and format, with an array in place of a string" do
    %i[uuid email password date datetime time duration boolean].each do |format|
      it "rejects the request because of the type if the format is #{format}" do
        contract = build_contract(request: proc { string :field, format: })

        expect(contract).to reject_request({ field: ["1"] })
          .with_message("Attribute 'field' must be a String, got Array")
      end
    end
  end

  describe "transform and cast" do
    describe "with a transform that returns the type cast expects" do
      it_behaves_like "an option on every level", :string,
                      { transform: ->(value:) { value.delete("$") }, cast: :integer }, passes: { "$42" => 42 }
    end

    describe "with a transform that returns the type cast gives" do
      it_behaves_like "an option on every level", :string,
                      { transform: ->(value:) { value.delete("$").to_i }, cast: :integer }, passes: { "$42" => 42 }
    end

    describe "with a transform that returns a date for a cast to a date" do
      it_behaves_like "an option on every level", :string,
                      { transform: ->(value:) { Date.strptime(value, "%d.%m.%Y") }, cast: :date },
                      passes: { "15.01.2025" => Date.new(2025, 1, 15) }
    end

    {
      time: ["2025-01-15T10:30:00Z", ->(value:) { Time.iso8601(value) }, Time.utc(2025, 1, 15, 10, 30)],
      datetime: [
        "2025-01-15T10:30:00Z", ->(value:) { DateTime.iso8601(value) }, DateTime.new(2025, 1, 15, 10, 30)
      ]
    }.each do |type, (sent, transform, received)|
      describe "with a transform that returns a #{type} for a cast to it" do
        it_behaves_like "an option on every level", :string, { transform:, cast: type }, passes: { sent => received }
      end
    end

    { time: Time, datetime: DateTime }.each do |type, received_class|
      it "gives #{received_class} with the same offset if transform returns a time with a zone for a cast to #{type}" do
        transform = ->(value:) { Time.iso8601(value).in_time_zone("Asia/Tokyo") }
        contract = build_contract(request: proc { string :field, transform:, cast: type })

        expect(contract.request({ field: "2025-01-15T10:30:00Z" })).to match(
          field: an_instance_of(received_class).and(having_attributes(iso8601: "2025-01-15T19:30:00+09:00"))
        )
      end
    end

    describe "with a transform that returns a number for a cast to an integer" do
      it_behaves_like "an option on every level", :string, { transform: ->(value:) { value.to_f }, cast: :integer },
                      passes: { "4.5" => 4 }, levels: %i[root]
    end

    describe "with an empty string, which transform does not get" do
      it_behaves_like "an option on every level", :string,
                      { transform: ->(value:) { "#{value}0" }, cast: :integer, required: false },
                      passes: { "" => nil, "1" => 10 }, levels: %i[root]
    end

    describe "with a transform that returns an array" do
      it_behaves_like "an option on every level", :string,
                      { transform: ->(value:) { value.split(",") }, cast: { to: :integer, message: "Enter a number" } },
                      rejects: ["1,2"], message: "Enter a number"
    end

    describe "with a transform that returns an object with a call method" do
      it "rejects the request with the text of the object and does not call it", :aggregate_failures do
        callable = instance_double(Proc, call: "no", to_s: "callable")
        contract = build_contract(request: proc { string :field, transform: ->(**) { callable }, cast: :boolean })

        expect { contract.request({ field: "yes" }) }
          .to raise_with_status(
            Treaty::Exceptions::Validation, 422, "Cast failed for attribute 'field' from 'string' to 'boolean'"
          ).caused_by(ArgumentError, "Cannot convert 'callable' to boolean")
        expect(callable).not_to have_received(:call)
      end
    end

    describe "with a transform that returns a value without the method cast calls" do
      it "rejects the request and keeps NoMethodError as the cause", :aggregate_failures do
        contract = build_contract(request: proc { date :starts_on, transform: ->(**) { 1 }, cast: :string })

        expect { contract.request({ starts_on: Date.new(2025, 1, 15) }) }.to raise_error(
          an_instance_of(Treaty::Exceptions::Validation).and(having_attributes(cause: a_kind_of(NoMethodError)))
        )
        expect(contract).not_to be_called
      end

      it "rejects the response" do
        contract = build_contract(response: proc { date :starts_on, transform: ->(**) { 1 }, cast: :string })

        expect(contract).to reject_response({ starts_on: Date.new(2025, 1, 15) })
      end
    end
  end

  describe "computed and another option" do
    describe "as" do
      it_behaves_like "an option on every level", :string,
                      { computed: ->(**) { "computed" }, as: :title, required: false },
                      passes: { "Hello" => "computed" }, as: :title, levels: %i[object element group]
    end

    describe "in, which does not check the result" do
      it_behaves_like "an option on every level", :string,
                      { computed: ->(**) { "archived" }, in: %w[draft], required: false },
                      passes: { "draft" => "archived" }
    end

    describe "format, which does not check the result" do
      it_behaves_like "an option on every level", :string,
                      { computed: ->(**) { "unknown" }, format: :email, required: false },
                      passes: { "ann@example.com" => "unknown" }
    end
  end

  describe "computed next to an attribute with transform, cast and as" do
    let(:sent) { { post: { price: "$42" } } }
    let(:received) { { post: { amount: 42, source: { price: "$42" } } } }
    let(:declaration) do
      proc do
        object :post do
          string :price, transform: ->(value:) { value.delete("$") }, cast: :integer, as: :amount
          string :source, :optional, computed: ->(**attributes) { attributes[:post] }
        end
      end
    end

    it "sees the value and the name the client sent" do
      expect(build_contract(request: declaration).request(sent)).to eq(received)
    end

    it "sees the value and the name the service returned" do
      expect(build_contract(response: declaration).respond(sent)).to eq(received)
    end
  end

  describe "type and required, with an empty array in place of a string" do
    %i[request response].each do |side|
      it "blames the type in a #{side}" do
        contract = build_contract(side => proc { string :title, :required })
        text = "Attribute 'title' must be a String, got Array"

        expect(contract).to(
          if side == :request
            reject_request({ title: [] }).with_message(text)
          else
            reject_response({ title: [] }).with_message("TestTreaty, version 1, response: #{text}")
          end
        )
      end
    end
  end

  shared_examples "a condition next to other options" do |side|
    it "default, which does not bring back an attribute that is left out" do
      contract = build_contract(
        side => proc do
          string :note
          string :status, default: "draft", if: ->(note:) { note == "Hello" }
        end
      )

      expect(%w[Hello Bye].map { |note| contract.through(side, { note: }) })
        .to eq([{ note: "Hello", status: "draft" }, { note: "Bye" }])
    end

    it "computed, whose lambda is not called for an attribute that is left out" do
      calls = []
      contract = build_contract(
        side => proc do
          string :note
          string :summary, computed: ->(note:) { calls.push(note).last }, if: ->(note:) { note == "Hello" }
        end
      )

      expect([%w[Hello Bye].map { |note| contract.through(side, { note: }) }, calls])
        .to eq([[{ note: "Hello", summary: "Hello" }, { note: "Bye" }], ["Hello"]])
    end

    it "default of another attribute, which it does not see" do
      contract = build_contract(
        side => proc do
          string :status, default: "draft"
          string :title, if: ->(status:) { status.nil? }
        end
      )

      expect(contract.through(side, { title: "Hello" })).to eq(status: "draft", title: "Hello")
    end

    it "cast of another attribute, whose value it sees before the conversion" do
      contract = build_contract(
        side => proc do
          string :page, cast: :integer
          string :title, if: ->(page:) { page == "5" }
        end
      )

      expect(contract.through(side, { page: "5", title: "Hello" })).to eq(page: 5, title: "Hello")
    end

    it "computed among other attributes, which stay in the order of declaration" do
      contract = build_contract(
        side => proc do
          string :first, if: ->(**) { true }
          string :second
          string :third, computed: ->(**) { "computed" }
          string :fourth, unless: ->(**) { false }
          string :fifth, default: "default"
          string :sixth
        end
      )

      expect(contract.through(side, { sixth: "6", fourth: "4", second: "2", first: "1" }).to_a).to eq(
        [[:first, "1"], [:second, "2"], [:third, "computed"], [:fourth, "4"], [:fifth, "default"], [:sixth, "6"]]
      )
    end
  end

  %i[request response].each do |side|
    describe "a condition in a #{side} and" do
      it_behaves_like "a condition next to other options", side
    end
  end

  describe "in any order" do
    options = {
      required: false,
      in: ["$42"],
      transform: ->(value:) { value.delete("$") },
      cast: :integer,
      default: -> { 0 },
      as: :amount
    }

    { "as they run" => options, "backwards" => options.to_a.reverse.to_h }.each do |order, ordered_options|
      describe "written #{order}" do
        it_behaves_like "an option on every level", :string, ordered_options,
                        passes: { "$42" => 42, nil => 0 }, rejects: ["42"], as: :amount,
                        levels: %i[object element group]
      end
    end
  end
end
