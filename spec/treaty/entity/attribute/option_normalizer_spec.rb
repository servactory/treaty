# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::OptionNormalizer do
  describe ".normalize" do
    context "with standard options using :is key" do
      context "when options are in simple mode" do
        it "normalizes required option" do
          result = described_class.normalize(required: true)

          expect(result).to eq(required: { is: true, message: nil })
        end

        it "normalizes as option" do
          result = described_class.normalize(as: :value)

          expect(result).to eq(as: { is: :value, message: nil })
        end

        it "normalizes multiple standard options" do
          result = described_class.normalize(required: true, as: :value)

          expect(result).to eq(
            required: { is: true, message: nil },
            as: { is: :value, message: nil }
          )
        end
      end

      context "when options are in advanced mode" do
        it "preserves advanced mode format for required" do
          result = described_class.normalize(
            required: { is: true, message: "Required field" }
          )

          expect(result).to eq(
            required: { is: true, message: "Required field" }
          )
        end

        it "preserves advanced mode format for as" do
          result = described_class.normalize(
            as: { is: :value, message: "Invalid format" }
          )

          expect(result).to eq(
            as: { is: :value, message: "Invalid format" }
          )
        end

        it "adds a message of nil if there is none" do
          result = described_class.normalize(
            required: { is: true }
          )

          expect(result).to eq(
            required: { is: true, message: nil }
          )
        end
      end
    end

    context "with inclusion option using :in key" do
      context "when option is in simple mode" do
        it "normalizes in option to inclusion with in key" do
          values = %w[twitter linkedin github]
          result = described_class.normalize(in: values)

          expect(result).to eq(
            inclusion: { in: values, message: nil }
          )
        end

        it "normalizes in option with array of symbols" do
          values = %i[active inactive pending]
          result = described_class.normalize(in: values)

          expect(result).to eq(
            inclusion: { in: values, message: nil }
          )
        end

        it "normalizes in option with range" do
          range = 1..10
          result = described_class.normalize(in: range)

          expect(result).to eq(
            inclusion: { in: range, message: nil }
          )
        end
      end

      context "when option is in advanced mode" do
        it "preserves advanced mode format for inclusion" do
          values = %w[twitter linkedin github]
          result = described_class.normalize(
            inclusion: { in: values, message: "Must be a valid provider" }
          )

          expect(result).to eq(
            inclusion: { in: values, message: "Must be a valid provider" }
          )
        end

        it "adds a message of nil if there is none" do
          values = %w[twitter linkedin github]
          result = described_class.normalize(
            inclusion: { in: values }
          )

          expect(result).to eq(
            inclusion: { in: values, message: nil }
          )
        end
      end
    end

    context "with mixed options" do
      it "normalizes both standard and inclusion options in simple mode" do
        result = described_class.normalize(
          required: true,
          as: :value,
          in: %w[twitter linkedin github]
        )

        expect(result).to eq(
          required: { is: true, message: nil },
          as: { is: :value, message: nil },
          inclusion: { in: %w[twitter linkedin github], message: nil }
        )
      end

      it "normalizes mixed simple and advanced mode options" do
        result = described_class.normalize(
          required: { is: true, message: "Required" },
          as: :value,
          in: %w[twitter linkedin github]
        )

        expect(result).to eq(
          required: { is: true, message: "Required" },
          as: { is: :value, message: nil },
          inclusion: { in: %w[twitter linkedin github], message: nil }
        )
      end

      it "keeps options in advanced mode as they are" do
        result = described_class.normalize(
          required: { is: true, message: "Required" },
          as: { is: :value, message: "Invalid" },
          inclusion: { in: %w[twitter linkedin github], message: "Invalid provider" }
        )

        expect(result).to eq(
          required: { is: true, message: "Required" },
          as: { is: :value, message: "Invalid" },
          inclusion: { in: %w[twitter linkedin github], message: "Invalid provider" }
        )
      end
    end

    it "takes the key of the value from the option" do
      result = described_class.normalize(cast: { to: :integer }, format: { is: :email }, in: { is: 1 })

      expect(result).to eq(
        cast: { to: :integer, message: nil },
        format: { is: :email, message: nil },
        inclusion: { in: { is: 1 }, message: nil }
      )
    end

    it "takes a hash with any other key for the value" do
      expect(described_class.normalize(default: { is: 1, other: 2 }))
        .to eq(default: { is: { is: 1, other: 2 }, message: nil })
    end

    it "keeps the order of the options" do
      expect(described_class.normalize(as: :id, required: true, in: [1]).keys).to eq(%i[as required inclusion])
    end

    describe "empty and false values" do
      it "returns an empty hash for an empty one" do
        result = described_class.normalize({})

        expect(result).to eq({})
      end

      it "keeps nil as the value" do
        result = described_class.normalize(required: nil)

        expect(result).to eq(required: { is: nil, message: nil })
      end

      it "keeps false as the value" do
        result = described_class.normalize(required: false)

        expect(result).to eq(required: { is: false, message: nil })
      end

      it "keeps an empty array as the list" do
        result = described_class.normalize(in: [])

        expect(result).to eq(inclusion: { in: [], message: nil })
      end
    end
  end

  describe ".keys_of" do
    it "gives the keys of the full form, for either name of an option" do
      expect(%i[in inclusion cast required].map { |key| described_class.keys_of(key) })
        .to eq([%i[in message], %i[in message], %i[to message], %i[is message]])
    end

    it "gives nil for an option that does not exist" do
      expect(described_class.keys_of(:requred)).to be_nil
    end
  end
end
