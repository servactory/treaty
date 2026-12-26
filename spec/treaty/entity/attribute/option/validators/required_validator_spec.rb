# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Validators::RequiredValidator do
  subject(:validator) do
    described_class.new(
      attribute_name: :title,
      attribute_path: "title",
      attribute_type: :string,
      option_schema:
    )
  end

  describe "#validate_schema!" do
    context "when required is true" do
      let(:option_schema) { { is: true, message: nil } }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end

    context "when required is false" do
      let(:option_schema) { { is: false, message: nil } }

      it "accepts it" do
        expect { validator.validate_schema! }.not_to raise_error
      end
    end
  end

  describe "#validate_value!" do
    context "when required: true" do
      let(:option_schema) { { is: true, message: nil } }

      context "with present value" do
        it "accepts a string" do
          expect { validator.validate_value!("hello", build_scope) }.not_to raise_error
        end

        it "accepts an array" do
          expect { validator.validate_value!([1, 2, 3], build_scope) }.not_to raise_error
        end

        it "accepts a hash" do
          expect { validator.validate_value!({ key: "value" }, build_scope) }.not_to raise_error
        end

        it "accepts an integer" do
          expect { validator.validate_value!(123, build_scope) }.not_to raise_error
        end

        it "accepts false" do
          expect { validator.validate_value!(false, build_scope) }.not_to raise_error
        end

        it "accepts zero" do
          expect { validator.validate_value!(0, build_scope) }.not_to raise_error
        end
      end

      context "with nil value" do
        it "raises validation error", :aggregate_failures do
          expect { validator.validate_value!(nil, build_scope) }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to eq(
                "Attribute 'title' is required but was not provided or is empty"
              )
            end
          )
        end
      end

      context "with empty string" do
        it "raises validation error", :aggregate_failures do
          expect { validator.validate_value!("", build_scope) }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to eq(
                "Attribute 'title' is required but was not provided or is empty"
              )
            end
          )
        end
      end

      context "with empty array" do
        it "raises validation error", :aggregate_failures do
          expect { validator.validate_value!([], build_scope) }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to eq(
                "Attribute 'title' is required but was not provided or is empty"
              )
            end
          )
        end
      end

      context "with empty hash" do
        it "raises validation error", :aggregate_failures do
          expect { validator.validate_value!({}, build_scope) }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to eq(
                "Attribute 'title' is required but was not provided or is empty"
              )
            end
          )
        end
      end

      context "with custom error message" do
        let(:option_schema) { { is: true, message: "Title is mandatory" } }

        it "uses custom message" do
          expect { validator.validate_value!(nil, build_scope) }.to(
            raise_error(Treaty::Exceptions::Validation, "Title is mandatory")
          )
        end
      end
    end

    context "when required: false" do
      let(:option_schema) { { is: false, message: nil } }

      it "accepts nil" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "accepts an empty string" do
        expect { validator.validate_value!("", build_scope) }.not_to raise_error
      end

      it "accepts an empty array" do
        expect { validator.validate_value!([], build_scope) }.not_to raise_error
      end

      it "accepts an empty hash" do
        expect { validator.validate_value!({}, build_scope) }.not_to raise_error
      end

      it "accepts a string" do
        expect { validator.validate_value!("hello", build_scope) }.not_to raise_error
      end
    end

    context "when option_schema is nil" do
      let(:option_schema) { nil }

      it "accepts nil, as if it were optional" do
        expect { validator.validate_value!(nil, build_scope) }.not_to raise_error
      end

      it "accepts an empty string" do
        expect { validator.validate_value!("", build_scope) }.not_to raise_error
      end
    end

    describe "values that look empty" do
      let(:option_schema) { { is: true, message: nil } }

      it "accepts a string of spaces" do
        expect { validator.validate_value!("   ", build_scope) }.not_to raise_error
      end

      it "accepts false" do
        expect { validator.validate_value!(false, build_scope) }.not_to raise_error
      end

      it "accepts 0" do
        expect { validator.validate_value!(0, build_scope) }.not_to raise_error
      end

      it "accepts 0.0" do
        expect { validator.validate_value!(0.0, build_scope) }.not_to raise_error
      end
    end
  end
end
