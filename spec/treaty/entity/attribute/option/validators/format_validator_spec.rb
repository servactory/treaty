# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Validators::FormatValidator do
  subject(:validator) do
    described_class.new(
      attribute_name: :test_attribute,
      attribute_path: "test_attribute",
      attribute_type:,
      option_schema:
    )
  end

  describe "#validate_schema!" do
    context "with string type" do
      let(:attribute_type) { :string }

      context "with valid format :email" do
        let(:option_schema) { { is: :email, message: nil } }

        it "accepts it" do
          expect { validator.validate_schema! }.not_to raise_error
        end
      end

      context "with valid format :uuid" do
        let(:option_schema) { { is: :uuid, message: nil } }

        it "accepts it" do
          expect { validator.validate_schema! }.not_to raise_error
        end
      end

      context "with valid format :password" do
        let(:option_schema) { { is: :password, message: nil } }

        it "accepts it" do
          expect { validator.validate_schema! }.not_to raise_error
        end
      end

      context "with valid format :date" do
        let(:option_schema) { { is: :date, message: nil } }

        it "accepts it" do
          expect { validator.validate_schema! }.not_to raise_error
        end
      end

      context "with valid format :datetime" do
        let(:option_schema) { { is: :datetime, message: nil } }

        it "accepts it" do
          expect { validator.validate_schema! }.not_to raise_error
        end
      end

      context "with valid format :time" do
        let(:option_schema) { { is: :time, message: nil } }

        it "accepts it" do
          expect { validator.validate_schema! }.not_to raise_error
        end
      end

      context "with valid format :duration" do
        let(:option_schema) { { is: :duration, message: nil } }

        it "accepts it" do
          expect { validator.validate_schema! }.not_to raise_error
        end
      end

      context "with valid format :boolean" do
        let(:option_schema) { { is: :boolean, message: nil } }

        it "accepts it" do
          expect { validator.validate_schema! }.not_to raise_error
        end
      end

      context "with unknown format" do
        let(:option_schema) { { is: :unknown_format, message: nil } }

        it "raises Definition that names the attribute and the format", :aggregate_failures do
          expect { validator.validate_schema! }.to(
            raise_error(Treaty::Exceptions::Definition) do |exception|
              expect(exception.message).to include("test_attribute")
              expect(exception.message).to include("unknown_format")
            end
          )
        end
      end
    end

    context "with non-string type" do
      let(:option_schema) { { is: :email, message: nil } }

      context "with integer type" do
        let(:attribute_type) { :integer }

        it "raises Definition that names the attribute and the type", :aggregate_failures do
          expect { validator.validate_schema! }.to(
            raise_error(Treaty::Exceptions::Definition) do |exception|
              expect(exception.message).to include("test_attribute")
              expect(exception.message).to include("integer")
            end
          )
        end
      end

      context "with boolean type" do
        let(:attribute_type) { :boolean }

        it "raises Definition that names the attribute and the type", :aggregate_failures do
          expect { validator.validate_schema! }.to(
            raise_error(Treaty::Exceptions::Definition) do |exception|
              expect(exception.message).to include("test_attribute")
              expect(exception.message).to include("boolean")
            end
          )
        end
      end
    end
  end

  describe "#validate_value!" do
    let(:attribute_type) { :string }

    context "with format :uuid" do
      let(:option_schema) { { is: :uuid, message: nil } }

      it "accepts valid UUID", :aggregate_failures do
        expect { validator.validate_value!("550e8400-e29b-41d4-a716-446655440000", build_scope) }.not_to raise_error
        expect { validator.validate_value!("6ba7b810-9dad-11d1-80b4-00c04fd430c8", build_scope) }.not_to raise_error
      end

      it "accepts nil" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "accepts an empty string but not spaces", :aggregate_failures do
        expect { validator.validate_value!("", build_scope) }.not_to raise_error
        expect { validator.validate_value!("   ", build_scope) }.to raise_error(Treaty::Exceptions::Validation)
      end

      it "rejects invalid UUID", :aggregate_failures do
        expect { validator.validate_value!("not-a-uuid", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to eq("Attribute 'test_attribute' has invalid uuid format")
          end
        )
      end

      it "rejects UUID without dashes" do
        expect { validator.validate_value!("550e8400e29b41d4a716446655440000", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation)
        )
      end
    end

    context "with format :email" do
      let(:option_schema) { { is: :email, message: nil } }

      it "accepts valid email", :aggregate_failures do
        expect { validator.validate_value!("user@example.com", build_scope) }.not_to raise_error
        expect { validator.validate_value!("john.doe@company.co.uk", build_scope) }.not_to raise_error
      end

      it "accepts nil" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects invalid email", :aggregate_failures do
        expect { validator.validate_value!("not-an-email", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to eq("Attribute 'test_attribute' has invalid email format")
          end
        )
      end

      it "rejects email without @" do
        expect { validator.validate_value!("userexample.com", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation)
        )
      end
    end

    context "with format :password" do
      let(:option_schema) { { is: :password, message: nil } }

      it "accepts valid password", :aggregate_failures do
        expect { validator.validate_value!("Password1", build_scope) }.not_to raise_error
        expect { validator.validate_value!("Abcd1234", build_scope) }.not_to raise_error
        expect { validator.validate_value!("Test1234Pass", build_scope) }.not_to raise_error
      end

      it "accepts nil" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects password without uppercase" do
        expect { validator.validate_value!("password1", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation)
        )
      end

      it "rejects password without lowercase" do
        expect { validator.validate_value!("PASSWORD1", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation)
        )
      end

      it "rejects password without digit" do
        expect { validator.validate_value!("Password", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation)
        )
      end

      it "rejects password too short" do
        expect { validator.validate_value!("Pass1", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation)
        )
      end

      it "rejects password too long" do
        expect { validator.validate_value!("Password123456789", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation)
        )
      end
    end

    context "with format :date" do
      let(:option_schema) { { is: :date, message: nil } }

      it "accepts valid date", :aggregate_failures do
        expect { validator.validate_value!("2025-01-15", build_scope) }.not_to raise_error
        expect { validator.validate_value!("2024-12-31", build_scope) }.not_to raise_error
      end

      it "rejects dates that are not in ISO 8601", :aggregate_failures do
        expect { validator.validate_value!("15/01/2025", build_scope) }.to raise_error(Treaty::Exceptions::Validation)
        expect { validator.validate_value!("2025/01/15", build_scope) }.to raise_error(Treaty::Exceptions::Validation)
      end

      it "accepts nil" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects invalid date", :aggregate_failures do
        expect { validator.validate_value!("not-a-date", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to eq("Attribute 'test_attribute' has invalid date format")
          end
        )
      end
    end

    context "with format :datetime" do
      let(:option_schema) { { is: :datetime, message: nil } }

      it "accepts valid datetime", :aggregate_failures do
        expect { validator.validate_value!("2025-01-15T10:30:00Z", build_scope) }.not_to raise_error
        expect { validator.validate_value!("2024-12-31 23:59:59", build_scope) }.not_to raise_error
      end

      it "accepts nil" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects invalid datetime", :aggregate_failures do
        expect { validator.validate_value!("not-a-datetime", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to eq("Attribute 'test_attribute' has invalid datetime format")
          end
        )
      end
    end

    context "with format :time" do
      let(:option_schema) { { is: :time, message: nil } }

      it "accepts valid time", :aggregate_failures do
        expect { validator.validate_value!("10:30:00", build_scope) }.not_to raise_error
        expect { validator.validate_value!("23:59:59", build_scope) }.not_to raise_error
        expect { validator.validate_value!("10:30 AM", build_scope) }.not_to raise_error
      end

      it "accepts nil" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects invalid time", :aggregate_failures do
        expect { validator.validate_value!("not-a-time", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to eq("Attribute 'test_attribute' has invalid time format")
          end
        )
      end
    end

    context "with format :duration" do
      let(:option_schema) { { is: :duration, message: nil } }

      it "accepts valid duration", :aggregate_failures do
        expect { validator.validate_value!("P1D", build_scope) }.not_to raise_error      # 1 day
        expect { validator.validate_value!("PT2H", build_scope) }.not_to raise_error     # 2 hours
        expect { validator.validate_value!("PT30M", build_scope) }.not_to raise_error    # 30 minutes
        expect { validator.validate_value!("P1W", build_scope) }.not_to raise_error      # 1 week
        expect { validator.validate_value!("PT1H30M", build_scope) }.not_to raise_error  # 1 hour 30 minutes
      end

      it "accepts nil" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects invalid duration", :aggregate_failures do
        expect { validator.validate_value!("not-a-duration", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation) do |exception|
            expect(exception.message).to eq("Attribute 'test_attribute' has invalid duration format")
          end
        )
      end

      it "rejects non-ISO 8601 duration format" do
        expect { validator.validate_value!("1 day", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation)
        )
      end
    end

    context "with format :boolean" do
      let(:option_schema) { { is: :boolean, message: nil } }

      it "accepts valid boolean strings", :aggregate_failures do
        expect { validator.validate_value!("true", build_scope) }.not_to raise_error
        expect { validator.validate_value!("false", build_scope) }.not_to raise_error
        expect { validator.validate_value!("0", build_scope) }.not_to raise_error
        expect { validator.validate_value!("1", build_scope) }.not_to raise_error
        expect { validator.validate_value!("TRUE", build_scope) }.not_to raise_error
        expect { validator.validate_value!("FALSE", build_scope) }.not_to raise_error
      end

      it "accepts nil" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "rejects invalid boolean strings", :aggregate_failures do
        expect { validator.validate_value!("yes", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation)
        )
        expect { validator.validate_value!("no", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation)
        )
        expect { validator.validate_value!("2", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation)
        )
      end
    end

    context "with custom error message" do
      let(:option_schema) { { is: :email, message: "Invalid email format" } }

      it "uses custom message" do
        expect { validator.validate_value!("not-an-email", build_scope) }.to(
          raise_error(Treaty::Exceptions::Validation, "Invalid email format")
        )
      end
    end
  end

  describe "in a contract" do
    include_context "with different time zones"

    describe "forms" do
      describe "format: name" do
        it_behaves_like "an option on every level", :string, { format: :email },
                        passes: { "ann@example.com" => "ann@example.com" }, rejects: ["ann"], entity: true
      end

      describe "format: { is: name }" do
        it_behaves_like "an option on every level", :string, { format: { is: :email } },
                        passes: { "ann@example.com" => "ann@example.com" }, rejects: ["ann"]
      end
    end

    wrong_offsets = [
      "2025-01-15 10:30:00  +0300", "2025-01-15 10:30:00 +03 00", "2025-01-15 10:30:00 +0300 ", "2025-01-15 +0300",
      "2025-01-15 10:30:00 0300", "2025-01-15 10:30:00 Z"
    ]

    formats = {
      uuid: {
        accepted: %w[550e8400-e29b-41d4-a716-446655440000 550E8400-E29B-41D4-A716-446655440000],
        rejected: %w[550e8400e29b41d4a716446655440000]
      },
      email: {
        accepted: %w[ann@example.com a@b],
        rejected: %w[ann.example.com]
      },
      password: {
        accepted: %w[Passw0rd Passw0rdPassw0rd],
        rejected: ["Passw0r", "Passw0rdPassw0rd1", "passw0rd", "PASSW0RD", "Password", " " * 8]
      },
      date: {
        accepted: [
          "2025-01-15", "20250115", "2025-W03-3", "2025-015", "2025-01-15T10:30:00Z", "2025-01-15 10:30:00 +0300",
          "2025-01-15 10:30:00.25 -0300"
        ],
        rejected: [
          "2024-02-30", "soon", "monday", "10", "01/02/2025", "15/01/2025", "15 Jan 2025", "2025-01-15 lorem",
          "2025-01", "--0115", "-W03-3", "250115", *wrong_offsets
        ]
      },
      datetime: {
        accepted: [
          "2025-01-15T10:30:00Z",
          "2025-01-15 10:30:00",
          "2025-01-15 10:30:00 UTC",
          "2025-01-15 10:30:00 +0300",
          "2025-01-15 10:30:00 +03:00",
          "2025-01-15 10:30:00 +03",
          "2025-01-15 10:30:00.25 -0300",
          "2025-01-15T10:30:00.123456+03:00",
          "20250115T103000",
          "20250115T1030+0300",
          "2025-01-15"
        ],
        rejected: [
          "2025-02-30T10:30:00Z", "soon", "10", "10:30", "15 Jan 2025 10:30", "2025-01-15T10:30:00Z lorem",
          "--0115T10:30:00", "250115T103000", *wrong_offsets
        ]
      },
      time: {
        accepted: [
          "10:30", "14:30", "10:30:00", "10:30 AM", "10:30 +0900", "10:30:15.25 -0300", "2025-01-15T10:30:00Z",
          "2025-01-15 10:30:00 +0300", "2025-01-15 10:30:00.25 -0300"
        ],
        rejected: [
          "soon", "10", "25:00", "10:60", "10:30 lorem", "10:30  +0900", "10:30 +09 00", "10:30 +0900 ", "10:30 0900",
          "10:30 Z", *wrong_offsets
        ]
      },
      duration: {
        accepted: %w[P1W PT1H30M],
        rejected: ["1 day"]
      },
      boolean: {
        accepted: %w[true TRUE True false FALSE False 1 0],
        rejected: %w[yes 2]
      }
    }

    formats.each do |format, values|
      describe format.to_s do
        it_behaves_like "an option on every level", :string, { format: },
                        passes: values[:accepted].to_h { |value| [value, value] }, rejects: values[:rejected],
                        levels: %i[root]
      end

      describe "#{format} with a line break after the value and with a space in place of it" do
        it_behaves_like "an option on every level", :string, { format: },
                        rejects: ["#{values[:accepted].first}\n", " "], levels: %i[root]
      end

      describe "#{format} of an optional attribute" do
        it_behaves_like "an option on every level", :string, { format:, required: false },
                        passes: { nil => nil, "" => "" }, levels: %i[root]
      end
    end

    describe "of dates and times" do
      def accepts?(options, value)
        build_contract(request: proc { string :field, **options }).request({ field: value })
        true
      rescue Treaty::Exceptions::Validation
        false
      end

      strings = formats.values_at(:date, :datetime, :time).flat_map(&:values).flatten.uniq

      strings.product(%i[date datetime time]).each do |string, type|
        it "agrees with cast about #{string.inspect} as #{type}" do
          expect(accepts?({ format: type }, string)).to be(accepts?({ cast: type }, string))
        end
      end
    end
  end
end
