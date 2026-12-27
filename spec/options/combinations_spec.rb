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
      it_behaves_like "an option on every level", :string, { cast: :integer, default: -> { "7" }, required: false },
                      passes: { nil => "7", "42" => 42 }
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

    describe "in, with an empty string" do
      it_behaves_like "an option on every level", :string, { required: true, in: %w[draft published] },
                      rejects: [""], message: "is required but was not provided or is empty"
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

    sources = %i[transform computed]

    {
      "\"7\" to an integer" => [:integer, "7", :integer, 7],
      "7.6 to an integer" => [:integer, 7.6, :integer, 7],
      "7 to a string" => [:string, 7, :string, "7"],
      "\"0\" to a boolean" => [:integer, "0", :boolean, false],
      "a string to a date" => [:date, "2025-01-15", :date, Date.new(2025, 1, 15)],
      "7 from a date to a string" => [:date, 7, :string, "7"]
    }.each do |title, (type, returned, to, received)|
      sources.each do |option|
        it "converts what #{option} returned by its own class: #{title}", :aggregate_failures do
          data = { field: TypeCatalog.fetch(type).valid.first }
          declaration = proc { attribute(:field, type, option => ->(**) { returned }, cast: to) }

          expect(build_contract(request: declaration).request(data)).to eql(field: received)
          expect(build_contract(response: declaration).respond(data)).to eql(field: received)
        end
      end
    end

    {
      integer: [1, "abc", 'ArgumentError (invalid value for Integer(): "abc")'],
      date: [Date.new(2025, 1, 15), "junk", "ArgumentError (Cannot convert 'junk' to date)"]
    }.each do |type, (sent, returned, error)|
      describe "with #{returned.inspect} in place of #{type}" do
        let(:lambda_of_contract) { ->(**) { returned } }
        let(:text) { "Cast failed for attribute 'field' from '#{type}' to '#{type}'" }

        it "rejects the request if transform returned it" do
          transform = lambda_of_contract
          contract = build_contract(request: proc { attribute(:field, type, transform:, cast: type) })

          expect { contract.request({ field: sent }) }
            .to raise_with_status(Treaty::Exceptions::Validation, 422, text)
        end

        it "blames the contract and not the client if computed returned it" do
          computed = lambda_of_contract
          contract = build_contract(request: proc { attribute(:field, type, computed:, cast: type) })

          expect { contract.request({}) }.to raise_with_status(
            Treaty::Exceptions::Execution,
            500,
            "TestTreaty, version 1: Option 'computed' returned a wrong value. #{text}. #{error}"
          )
        end
      end
    end

    describe "with a value of a class that cast does not know" do
      let(:account) do
        stub_const("Account", Class.new do
          %i[call to_s to_str to_i to_int iso8601 to_date to_time to_datetime].each do |name|
            define_method(name) { |*| raise ActiveRecord::RecordNotFound, "Called #{name}" }
          end
        end).new
      end

      %i[integer string boolean date time datetime].each do |to|
        it "rejects the request and does not call the methods of an object, to #{to}" do
          returned = account
          contract = build_contract(request: proc { string :field, transform: ->(**) { returned }, cast: to })

          expect { contract.request({ field: "Hello" }) }.to raise_with_status(
            Treaty::Exceptions::Validation, 422, "Cast failed for attribute 'field' from 'string' to '#{to}'"
          ).caused_by(ArgumentError, "Cannot convert 'Account' to #{to}")
        end
      end

      it "rejects the response" do
        returned = account
        contract = build_contract(response: proc { date :field, transform: ->(**) { returned }, cast: :string })

        expect { contract.respond({ field: Date.new(2025, 1, 15) }) }.to raise_with_status(
          Treaty::Exceptions::Execution,
          500,
          "TestTreaty, version 1, response: Cast failed for attribute 'field' from 'date' to 'string'. " \
          "ArgumentError (Cannot convert 'Account' to string)"
        ).caused_by(ArgumentError, "Cannot convert 'Account' to string")
      end

      { "an array" => [["1"], "Array"], "a symbol" => [:yes, "Symbol"] }.each do |title, (returned, name)|
        it "rejects #{title}" do
          contract = build_contract(request: proc { string :field, transform: ->(**) { returned }, cast: :boolean })

          expect { contract.request({ field: "Hello" }) }.to raise_with_status(
            Treaty::Exceptions::Validation, 422, "Cast failed for attribute 'field' from 'string' to 'boolean'"
          ).caused_by(ArgumentError, "Cannot convert '#{name}' to boolean")
        end
      end

      it "rejects a value of a known class if there is no such conversion" do
        contract = build_contract(request: proc { string :field, transform: ->(**) { true }, cast: :date })

        expect { contract.request({ field: "Hello" }) }.to raise_with_status(
          Treaty::Exceptions::Validation, 422, "Cast failed for attribute 'field' from 'string' to 'date'"
        ).caused_by(ArgumentError, "Cannot convert 'TrueClass' to date")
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

  describe "computed next to a required attribute whose default is nil" do
    title = proc { string :title, :required, default: nil }
    slug = proc { string :slug, computed: ->(title:) { title.upcase } }

    { "after" => [title, slug], "before" => [slug, title] }.each do |place, fields|
      it "does not run if that attribute was not sent, #{place} it" do
        contract = build_contract(request: proc { fields.each { |field| instance_eval(&field) } })

        expect { contract.request({}) }.to raise_with_status(
          Treaty::Exceptions::Validation, 422, "Attribute 'title' is required but was not provided or is empty"
        )
      end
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
