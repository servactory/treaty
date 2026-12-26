# frozen_string_literal: true

RSpec.describe "Loading of contracts" do # rubocop:disable RSpec/DescribeClass
  it "accepts every contract and entity of the sandbox at once" do
    expect { Rails.application.eager_load! }.not_to raise_error
  end

  describe "of a file that failed once" do
    # Ruby keeps the class after the failure and runs the file in it again.
    let!(:entity) { stub_const("PostEntity", Class.new(Treaty::Entity::Base)) }
    let(:directory) { File.realpath(Dir.mktmpdir) }
    let(:file) { File.join(directory, "post_entity.rb") }
    let(:attributes) do
      <<~RUBY
        string :title
        use_entity AuthorEntity
        object(:_self) { integer :page }
        object(:_self) { integer :limit, as: :per_page }
        object(:_self) { object(:_self) { string :locale } }
        %i[first second].each { |name| object(:_self) { string name } }
        object(:address) { string :city }
      RUBY
    end

    before { define_entity("AuthorEntity") { string :name } }
    after { FileUtils.remove_entry(directory) }

    def load_with(last_attribute)
      File.write(file, "class PostEntity < Treaty::Entity::Base\n#{attributes}#{last_attribute}\nend\n")
      load file
    end

    it "shows the same error again and loads as soon as it is fixed", :aggregate_failures do
      3.times do
        expect { load_with('string :age, cast: "integer"') }.to raise_with_status(
          Treaty::Exceptions::Definition, 500, "Option 'cast' for attribute 'age' must be a Symbol. Got: String"
        )
      end
      load_with("string :age, cast: :integer")

      expect(entity.collection_of_attributes.names)
        .to eq(%i[title name page limit locale first second address age])
    end

    it "is an error if a name is declared on another line, every time", :aggregate_failures do
      2.times do
        expect { load_with("string :title") }.to raise_with_status(
          Treaty::Exceptions::Definition, 500, "Attribute 'title' is already declared at #{file}:2"
        )
      end
    end
  end

  describe "of a contract that failed once" do
    let!(:treaty) { stub_const("PostTreaty", Class.new(Treaty::Action::Base)) }
    let(:directory) { File.realpath(Dir.mktmpdir) }
    let(:file) { File.join(directory, "post_treaty.rb") }

    after { FileUtils.remove_entry(directory) }

    def load_with(last_version)
      File.write(file, <<~RUBY)
        class PostTreaty < Treaty::Action::Base
          version(1, default: true) { response(200) { string :id }; delegate_to ->(**) { { id: "1" } } }
          [2, 3].each { |number| version(number) { response 204; delegate_to ->(**) { {} } } }
          #{last_version}
        end
      RUBY
      load file
    end

    def loaded_versions
      treaty.info.versions.map { |version| version.fetch(:version) }
    end

    {
      "outside of a version" => ["raise 'No file'", RuntimeError, "No file"],
      "inside of a version" => [
        "version(4) { response(200) { string :title, cast: 1 } }",
        Treaty::Exceptions::Definition,
        "Option 'cast' for attribute 'title' must be a Symbol. Got: Integer"
      ],
      "in a second default version" => [
        "version(4, default: true) { response 204; delegate_to ->(**) {} }",
        Treaty::Exceptions::Definition,
        "Cannot have multiple versions marked as default. Only one version can be the default. " \
        "Please review your treaty definition and ensure only one version has 'default: true'."
      ]
    }.each do |place, (code, exception, message)|
      it "shows an error #{place} again and loads as soon as it is fixed", :aggregate_failures do
        3.times do
          expect { load_with(code) }.to raise_with_status(exception, 500, message)
          expect(loaded_versions).to eq(%w[1 2 3])
        end
        load_with("version(4) { response 204; delegate_to ->(**) { {} } }")

        expect(loaded_versions).to eq(%w[1 2 3 4])
        expect(treaty.call!(version: nil, params: {}).data).to eq(id: "1")
      end
    end

    it "is an error if a version is declared on another line, every time", :aggregate_failures do
      2.times do
        expect { load_with('version("1.0.0") { response 204; delegate_to ->(**) {} }') }.to raise_with_status(
          Treaty::Exceptions::Definition, 500, "Version 1.0.0 is already declared as 1 at #{file}:2"
        )
      end
    end

    it "takes the version of the last load", :aggregate_failures do
      load_with("")
      loaded = treaty.info.versions.first.dig(:executor, :executor)
      load_with("")

      expect(loaded_versions).to eq(%w[1 2 3])
      expect(treaty.info.versions.first.dig(:executor, :executor)).not_to equal(loaded)
    end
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
