# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Validators::InclusionValidator do
  subject(:validator) do
    described_class.new(
      attribute_name: :provider,
      attribute_path: "provider",
      attribute_type: :string,
      option_schema:
    )
  end

  describe "#validate_schema!" do
    context "with non-empty array" do
      let(:option_schema) { { in: %w[twitter linkedin github], message: nil } }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end

    context "with array containing one element" do
      let(:option_schema) { { in: ["single"], message: nil } }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end

    context "with empty array" do
      let(:option_schema) { { in: [], message: nil } }

      it "raises Definition that names the attribute", :aggregate_failures do
        expect { validator.validate_schema! }.to(
          raise_error(Treaty::Exceptions::Definition) do |exception|
            expect(exception.message).to include("provider")
          end
        )
      end
    end

    context "with nil value" do
      let(:option_schema) { { in: nil, message: nil } }

      it "raises Definition that names the attribute", :aggregate_failures do
        expect { validator.validate_schema! }.to(
          raise_error(Treaty::Exceptions::Definition) do |exception|
            expect(exception.message).to include("provider")
          end
        )
      end
    end

    context "with String value" do
      let(:option_schema) { { in: "twitter,linkedin,github", message: nil } }

      it "raises Definition that names the attribute", :aggregate_failures do
        expect { validator.validate_schema! }.to(
          raise_error(Treaty::Exceptions::Definition) do |exception|
            expect(exception.message).to include("provider")
          end
        )
      end
    end

    context "with Integer value" do
      let(:option_schema) { { in: 123, message: nil } }

      it "raises Definition that names the attribute", :aggregate_failures do
        expect { validator.validate_schema! }.to(
          raise_error(Treaty::Exceptions::Definition) do |exception|
            expect(exception.message).to include("provider")
          end
        )
      end
    end
  end

  describe "#validate_value!" do
    context "with string values" do
      let(:option_schema) { { in: %w[twitter linkedin github], message: nil } }

      it "accepts value in the list", :aggregate_failures do
        expect { validator.validate_value!("twitter", build_scope) }.not_to raise_error
        expect { validator.validate_value!("linkedin", build_scope) }.not_to raise_error
        expect { validator.validate_value!("github", build_scope) }.not_to raise_error
      end

      it "accepts nil (handled by RequiredValidator)" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects value not in the list", :aggregate_failures do
        expect { validator.validate_value!("facebook", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("provider")
            expect(exception.message).to include("facebook")
            expect(exception.message).to include("twitter, linkedin, github")
          end
        )
      end

      it "rejects empty string if not in the list", :aggregate_failures do
        expect { validator.validate_value!("", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("provider")
            expect(exception.message).to include("twitter, linkedin, github")
          end
        )
      end
    end

    context "with integer values" do
      let(:option_schema) { { in: [1, 2, 3, 5, 10], message: nil } }

      it "accepts value in the list", :aggregate_failures do
        expect { validator.validate_value!(1, build_scope) }.not_to raise_error
        expect { validator.validate_value!(5, build_scope) }.not_to raise_error
        expect { validator.validate_value!(10, build_scope) }.not_to raise_error
      end

      it "rejects value not in the list", :aggregate_failures do
        expect { validator.validate_value!(4, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("provider")
            expect(exception.message).to include("4")
            expect(exception.message).to include("1, 2, 3, 5, 10")
          end
        )
      end
    end

    context "with symbol values" do
      let(:option_schema) { { in: %i[active inactive pending], message: nil } }

      it "accepts value in the list", :aggregate_failures do
        expect { validator.validate_value!(:active, build_scope) }.not_to raise_error
        expect { validator.validate_value!(:inactive, build_scope) }.not_to raise_error
        expect { validator.validate_value!(:pending, build_scope) }.not_to raise_error
      end

      it "rejects value not in the list", :aggregate_failures do
        expect { validator.validate_value!(:deleted, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("provider")
            expect(exception.message).to include("deleted")
            expect(exception.message).to include("active, inactive, pending")
          end
        )
      end
    end

    context "with mixed type values" do
      let(:option_schema) { { in: [1, "two", :three, true], message: nil } }

      it "accepts integer from the list" do
        expect { validator.validate_value!(1, build_scope) }.not_to raise_error
      end

      it "accepts string from the list" do
        expect { validator.validate_value!("two", build_scope) }.not_to raise_error
      end

      it "accepts symbol from the list" do
        expect { validator.validate_value!(:three, build_scope) }.not_to raise_error
      end

      it "accepts boolean from the list" do
        expect { validator.validate_value!(true, build_scope) }.not_to raise_error
      end

      it "rejects value not in the list", :aggregate_failures do
        expect { validator.validate_value!(false, build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to include("provider")
            expect(exception.message).to include("false")
          end
        )
      end
    end

    context "with custom error message" do
      let(:option_schema) { { in: %w[twitter linkedin github], message: "Invalid social provider" } }

      it "uses custom message" do
        expect { validator.validate_value!("facebook", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation, "Invalid social provider")
        )
      end
    end

    describe "a short list" do
      context "with boolean values" do
        let(:option_schema) { { in: [true, false], message: nil } }

        it "accepts true" do
          expect { validator.validate_value!(true, build_scope) }.not_to raise_error
        end

        it "accepts false" do
          expect { validator.validate_value!(false, build_scope) }.not_to raise_error
        end

        it "rejects string 'true'" do
          expect { validator.validate_value!("true", build_scope) }.to(
            raise_error(Treaty::Exceptions::Validation)
          )
        end

        it "rejects integer 1" do
          expect { validator.validate_value!(1, build_scope) }.to(
            raise_error(Treaty::Exceptions::Validation)
          )
        end
      end

      context "with single allowed value" do
        let(:option_schema) { { in: ["only_this"], message: nil } }

        it "accepts the only allowed value" do
          expect { validator.validate_value!("only_this", build_scope) }.not_to raise_error
        end

        it "rejects any other value" do
          expect { validator.validate_value!("anything_else", build_scope) }.to(
            raise_error(Treaty::Exceptions::Validation)
          )
        end
      end
    end
  end

  describe "forms" do
    {
      "in: [...]" => { in: %w[draft published] },
      "in: { in: [...] }" => { in: { in: %w[draft published] } },
      "inclusion: { in: [...] }" => { inclusion: { in: %w[draft published] } }
    }.each do |form, options|
      describe form do
        it_behaves_like "an option on every level", :string, options,
                        passes: { "published" => "published" }, rejects: ["archived"], levels: %i[root]
      end
    end
  end

  describe "with a list of strings" do
    it_behaves_like "an option on every level", :string, { in: %w[draft published] },
                    passes: { "draft" => "draft", "published" => "published" }, rejects: %w[archived Draft]
    it_behaves_like "an option on every level", :string, { in: %w[draft published] },
                    passes: { "draft" => "draft" }, rejects: ["archived"], entity: true
  end

  describe "with a list of integers" do
    it_behaves_like "an option on every level", :integer, { in: [10, 2**64] },
                    passes: { 10 => 10, 2**64 => 2**64 }, rejects: [1, 11], levels: %i[root]
  end

  describe "with a list of true and false" do
    it_behaves_like "an option on every level", :boolean, { in: [true, false] },
                    passes: { true => true, false => false }, rejects: ["true", 1], levels: %i[root]
  end

  describe "with a list of true alone" do
    it_behaves_like "an option on every level", :boolean, { in: [true] },
                    passes: { true => true }, rejects: [false], levels: %i[root]
  end

  describe "with a list of values of several types" do
    it_behaves_like "an option on every level", :string, { in: ["draft", 1, true] },
                    passes: { "draft" => "draft" }, rejects: %w[1 true], levels: %i[root]
    it_behaves_like "an option on every level", :integer, { in: ["1", 2] },
                    passes: { 2 => 2 }, rejects: [1], levels: %i[root]
  end

  describe "with a list of dates" do
    it_behaves_like "an option on every level", :date, { in: [Date.new(2025, 1, 15)] },
                    passes: { Date.new(2025, 1, 15) => Date.new(2025, 1, 15) },
                    rejects: [Date.new(2025, 1, 16)], levels: %i[root]
  end

  describe "with a list of times" do
    it_behaves_like "an option on every level", :time, { in: [Time.utc(2025, 1, 15, 10, 30)] },
                    passes: {
                      Time.utc(2025, 1, 15, 10, 30) => Time.utc(2025, 1, 15, 10, 30),
                      Time.new(2025, 1, 15, 12, 30, 0, "+02:00") => Time.utc(2025, 1, 15, 10, 30)
                    },
                    rejects: [Time.utc(2025, 1, 15, 10, 31)], levels: %i[root]
    it_behaves_like "an option on every level", :datetime, { in: [DateTime.new(2025, 1, 15, 10, 30)] },
                    passes: { DateTime.new(2025, 1, 15, 10, 30) => DateTime.new(2025, 1, 15, 10, 30) },
                    rejects: [DateTime.new(2025, 1, 15, 10, 31)], levels: %i[root]
  end

  describe "of an optional attribute" do
    it_behaves_like "an option on every level", :string, { in: %w[draft published], required: false },
                    passes: { nil => nil }, rejects: [""]
  end

  describe "for an object of a service whose method fails" do
    let(:contract) { build_contract(response: proc { object(:country, in: [{ code: "no" }]) { string :code } }) }

    def respond_with(&methods)
      country = stub_const("Country", Class.new { def code = "se" }.tap { |klass| klass.class_eval(&methods) }).new

      contract.respond({ country: })
    end

    def raise_breakdown(error)
      text = "TestTreaty, version 1: Checking the data raised #{error}"

      raise_with_status(Treaty::Exceptions::Execution, 500, text)
    end

    it "is a breakdown if `to_s` raises an exception with a status" do
      expect { respond_with { def to_s = raise(ActiveRecord::RecordNotFound, "No country") } }
        .to raise_breakdown("ActiveRecord::RecordNotFound (No country)").without_cause.raised_in(__FILE__)
    end

    it "is a breakdown if `to_s` raises any other exception" do
      expect { respond_with { def to_s = raise("No country") } }
        .to raise_breakdown("RuntimeError (No country)").caused_by(RuntimeError, "No country").raised_in(__FILE__)
    end

    it "is a breakdown if `==` raises an exception with a status" do
      # A hash asks an object that has `to_hash` to compare itself.
      expect do
        respond_with do
          def to_hash = { code: }
          def ==(_other) = raise(ActiveRecord::RecordNotFound, "No country")
        end
      end.to raise_breakdown("ActiveRecord::RecordNotFound (No country)").without_cause.raised_in(__FILE__)
    end
  end

  it "names the allowed objects even if the one of a service has no name" do
    country = stub_const("Country", Struct.new(:code, :name) { def to_s = name })
    allowed = country.new("no", "Norway")
    contract = build_contract(response: proc { object(:country, type: Country, in: [allowed]) { string :code } })

    expect { contract.respond({ country: country.new("se", nil) }) }.to raise_with_status(
      Treaty::Exceptions::Execution,
      500,
      "TestTreaty, version 1, response: Attribute 'country' must be one of: Norway. Got: ''"
    ).without_cause
  end

  it "does not let an object of a service decide whether it is in the list" do
    country = Class.new do
      def code = "se"
      def ==(_other) = true
    end.new
    contract = build_contract(response: proc { object(:country, in: [{ code: "no" }]) { string :code } })

    expect(contract).to reject_response({ country: }).naming(:country)
  end

  %i[computed default].each do |option|
    describe "for an object from #{option} whose method fails in a request" do
      def request_with(option, error)
        code = Class.new { define_method(:inspect) { raise error } }.new
        contract = build_contract(
          request: proc do
            object(:post, :optional, option => -> { { country: { code: } } }) do
              object(:country, in: [{ code: "no" }]) { string :code }
            end
          end
        )

        contract.request({})
      end

      it "is a refusal if the exception has a status" do
        error = ActiveRecord::RecordNotFound.new("No country")

        expect { request_with(option, error) }
          .to raise_with_status(Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found")
          .caused_by(ActiveRecord::RecordNotFound, "No country")
      end

      it "is a breakdown if the exception has no status" do
        text = "TestTreaty, version 1: Checking the data raised RuntimeError (No country)"

        expect { request_with(option, RuntimeError.new("No country")) }
          .to raise_with_status(Treaty::Exceptions::Execution, 500, text)
          .caused_by(RuntimeError, "No country").raised_in(__FILE__)
      end
    end
  end

  %i[request response].each do |side|
    describe "on an attribute with a block in a #{side}" do
      let(:rejection) { side == :request ? :reject_request : :reject_response }

      it "compares a whole object, undeclared fields included", :aggregate_failures do
        declaration = proc { object(:range, in: [{ from: 1 }, { from: 5 }]) { integer :from } }

        expect(build_contract(side => declaration).through(side, { range: { from: 5 } })).to eq(range: { from: 5 })
        expect(build_contract(side => declaration)).to public_send(rejection, { range: { from: 2 } }).naming(:range)
        expect(build_contract(side => declaration))
          .to public_send(rejection, { range: { from: 1, to: 2 } }).naming(:range)
      end

      it "compares a whole array", :aggregate_failures do
        declaration = proc { array(:ids, in: [[1, 2], [3]]) { integer :_self } }

        expect(build_contract(side => declaration).through(side, { ids: [1, 2] })).to eq(ids: [1, 2])
        expect(build_contract(side => declaration)).to public_send(rejection, { ids: [1] })
          .with_message(a_string_ending_with("Attribute 'ids' must be one of: [1, 2], [3]. Got: '[1]'"))
      end
    end
  end
end
