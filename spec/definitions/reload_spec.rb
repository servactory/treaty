# frozen_string_literal: true

RSpec.describe "Loading of contracts" do # rubocop:disable RSpec/DescribeClass
  it "accepts every contract and entity of the sandbox at once" do
    expect { Rails.application.eager_load! }.not_to raise_error
  end

  describe "with an error inside of several blocks" do
    let(:declaration) do
      proc do
        string :title

        object :post do
          array :comments do
            object :author do
              string :name, cast: "integer"
            end
          end
        end
      end
    end

    def first_line_outside_of_the_gem(error)
      line = error.backtrace_locations.find { |location| !location.path.start_with?("#{Treaty::Engine.root}/lib/") }

      [line.path, line.lineno]
    end

    {
      "a request" => ->(spec, side) { spec.build_contract(request: side) },
      "a response" => ->(spec, side) { spec.build_contract(response: side) },
      "an entity" => ->(spec, side) { spec.define_entity(&side) }
    }.each do |place, load|
      it "names the whole path and points at the line of the attribute in #{place}", :aggregate_failures do
        expect { load.call(self, declaration) }.to raise_error(Treaty::Exceptions::Definition) { |error|
          expect(error.message)
            .to eq("Option 'cast' for attribute 'post.comments[].author.name' must be a Symbol. Got: String")
          expect(first_line_outside_of_the_gem(error)).to eq([__FILE__, declaration.source_location.last + 6])
        }
      end
    end

    it "points at the line of an object without attributes", :aggregate_failures do
      line = nil
      declaration = proc do
        object :post do
          line = __LINE__ + 1
          object :author do # rubocop:disable Lint/EmptyBlock
          end
          string :title
        end
      end

      expect { build_contract(request: declaration) }.to raise_error(Treaty::Exceptions::Definition) { |error|
        expect(first_line_outside_of_the_gem(error)).to eq([__FILE__, line])
      }
    end
  end
end
