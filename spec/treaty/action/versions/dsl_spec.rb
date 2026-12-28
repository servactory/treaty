# frozen_string_literal: true

RSpec.describe Treaty::Action::Versions::DSL do
  let(:body) do
    proc do
      request { string :unused, :optional }
      response(200) { string :unused, :optional }
      delegate_to ->(**) { {} }
    end
  end

  it "rejects two default versions" do
    version_body = body

    expect do
      define_treaty do
        version(1, default: true, &version_body)
        version(2, default: true, &version_body)
      end
    end.to raise_declaration_error(
      "TestTreaty: Versions 1 and 2 are both the default. Only one version can be the default"
    )
  end

  describe "in a contract that has a class method `call`" do
    def define_versions(defaults)
      version_body = body

      define_treaty do
        define_singleton_method(:call) { |*| raise("Called") }

        defaults.each { |number, default| version(number, default:, &version_body) }
      end
    end

    it "names the contract with two default versions and does not call it" do
      expect { define_versions({ 1 => true, 2 => true }) }.to raise_declaration_error(
        "TestTreaty: Versions 1 and 2 are both the default. Only one version can be the default"
      )
    end

    it "names the contract with an incorrect default and the class of the value, and calls neither" do
      stub_const("Setting", Class.new { def self.call(*) = raise("Called") })

      expect { define_versions({ 1 => Setting.new }) }.to raise_declaration_error(
        "TestTreaty, version 1: Option 'default' must be true or false, or a lambda that returns one of them, " \
        "got: Setting"
      )
    end
  end

  describe "with a number that is taken" do
    { 1 => "1.0.0", "1.0.0" => 1, [2, 0] => 2 }.each do |first, second|
      it "rejects version #{second.inspect} after version #{first.inspect} and names the place", :aggregate_failures do
        version_body = body
        line = nil

        expect do
          define_treaty do
            version(first, &version_body).then { line = __LINE__ }
            version(second, &version_body)
          end
        end.to raise_error(Treaty::Exceptions::Definition) { |error|
          expect(error.message).to eq(
            "Version #{second} is already declared as #{Array(first).join('.')} at #{__FILE__}:#{line}"
          )
        }
      end
    end
  end

  describe "a contract whose file is loaded again" do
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
        "PostTreaty: Versions 1 and 4 are both the default. Only one version can be the default"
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

    it "takes the versions of the last load", :aggregate_failures do
      load_with("")
      loaded = treaty.info.versions.first.dig(:executor, :executor)
      load_with("")

      expect(loaded_versions).to eq(%w[1 2 3])
      expect(treaty.info.versions.first.dig(:executor, :executor)).not_to equal(loaded)
    end
  end
end
