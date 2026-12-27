# frozen_string_literal: true

RSpec.describe "Configuration of an application" do
  let(:app) { build_app { post "notes", to: "notes#create" } }

  def send_note(params)
    post "/notes", params:, as: :json, headers: version_header("1")
  end

  def raise_definition(message)
    raise_with_status(Treaty::Exceptions::Definition, 500, message)
  end

  describe "the version" do
    around do |example|
      version = Treaty::Engine.config.treaty.version
      example.run
    ensure
      Treaty::Engine.configure { |config| config.version = version }
    end

    before do
      define_treaty("Notes::CreateTreaty") do
        { 1 => false, 2 => true }.each do |number, default|
          version number, default: do
            request { string :title }
            response(200) { integer :version }
            delegate_to ->(**) { { version: number } }
          end
        end
      end
      define_controller("NotesController") { treaty :create }
    end

    def send_note_with(version)
      Treaty::Engine.configure { |config| config.version = version }
      send_note({ title: "Hello" })
    end

    it "is nil at first" do
      expect(Treaty::Configuration.new.version).to be_nil
    end

    { "nil" => nil, "a lambda that returns nil" => ->(_controller) {} }.each do |title, version|
      it "can be #{title}, which gives the default version" do
        send_note_with(version)

        expect(response).to have_http_status(:ok) & have_json_body(version: 2)
      end
    end

    it "can be a lambda, which gets the controller" do
      send_note_with(->(controller) { controller.request.headers["Accept"][/v(\d)/, 1] })

      expect(response).to have_http_status(:ok) & have_json_body(version: 1)
    end

    it "can be any object with the method call" do
      reader = Class.new { def call(controller) = controller.request.headers["Accept"][/v(\d)/, 1] }

      send_note_with(reader.new)

      expect(response).to have_http_status(:ok) & have_json_body(version: 1)
    end

    describe "if it fails" do
      let(:log) { StringIO.new }

      before do
        logger = Logger.new(log, formatter: ->(severity, _time, _program, text) { "#{severity} #{text}\n" })
        allow(Rails).to receive(:logger).and_return(logger)
      end

      it "raises Execution with the original error in cause" do
        expect { send_note_with(->(_controller) { raise "No connection" }) }
          .to raise_with_status(
            Treaty::Exceptions::Execution,
            500,
            "Option 'version' of Treaty configuration raised RuntimeError (No connection)"
          ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
      end

      it "answers with the status of the error in Rails and explains it in one line of the log", :aggregate_failures do
        send_note_with(->(_controller) { raise ActiveRecord::RecordNotFound, "Couldn't find Client" })

        expect(response).to(
          have_http_status(:not_found) & have_json_body(error: { message: "Request rejected: Not Found" })
        )
        expect(log.string.lines.grep(/RecordNotFound/)).to contain_exactly(
          a_string_starting_with(
            "INFO Option 'version' of Treaty configuration raised " \
            "ActiveRecord::RecordNotFound (Couldn't find Client), #{__FILE__}:"
          )
        )
      end

      it "answers with the text of a Failure" do
        send_note_with(->(_controller) { raise Treaty::Exceptions::Failure, "Unknown client" })

        expect(response).to(
          have_http_status(:unprocessable_content) & have_json_body(error: { message: "Unknown client" })
        )
      end
    end
  end

  describe "the check of values" do
    def validate(**settings)
      configuration = Treaty::Configuration.new
      settings.each { |name, value| configuration.public_send(:"#{name}=", value) }
      configuration.validate!
    end

    { 1 => "Integer", "1" => "String", false => "FalseClass" }.each do |value, type|
      it "raises Definition for config.version = #{value.inspect}" do
        expect { validate(version: value) }.to raise_definition(
          "Option 'version' of Treaty configuration must respond to 'call' or be nil, got: #{type}"
        )
      end
    end

    it "accepts an object with the method call as config.version" do
      reader = Class.new { def call(_controller) = "1" }

      expect { validate(version: reader.new) }.not_to raise_error
    end

    [nil, 0, -1, 5.0, "5"].each do |value|
      it "raises Definition for config.attribute_nesting_level = #{value.inspect}" do
        expect { validate(attribute_nesting_level: value) }.to raise_definition(
          "Option 'attribute_nesting_level' of Treaty configuration must be a positive Integer, got: #{value.inspect}"
        )
      end
    end
  end

  describe "of an application that starts" do
    let(:root) { File.realpath(Dir.mktmpdir) }

    let(:contract) do
      <<~RUBY
        class Notes::CreateTreaty < Treaty::Action::Base
          puts "Contract is loaded"

          version 1, default: true do
            request { object(:a) { object(:b) { object(:c) { object(:d) { object(:e) { object(:f) { string :title } } } } } } }
            response(200) { string :title }
            delegate_to ->(params:) { params.dig(:a, :b, :c, :d, :e, :f) }
          end
        end
      RUBY
    end

    # Sends one request to the application, or prints why it has not started.
    let(:script) do
      <<~RUBY
        require "action_controller/railtie"
        require "treaty"

        class Probe < Rails::Application
          config.root = ARGV.fetch(0)
          config.eager_load = ARGV.fetch(1) == "true"
          config.logger = Logger.new(nil)
          config.secret_key_base = "secret"
        end

        begin
          Probe.initialize!
          puts "Application is started"
          Probe.routes.draw { post "notes", to: "notes#create" }
          input = { a: { b: { c: { d: { e: { f: { title: "Hello" } } } } } } }.to_json
          puts Rack::MockRequest.new(Probe).post("/notes", input:, "CONTENT_TYPE" => "application/json").body
        rescue Treaty::Exceptions::Definition => e
          puts e.message
        end
      RUBY
    end

    before do
      write_files(
        root,
        "app/treaties/notes/create_treaty.rb" => contract,
        "app/controllers/notes_controller.rb" => <<~RUBY
          class NotesController < ActionController::API
            treaty :create
          end
        RUBY
      )
    end

    after { FileUtils.remove_entry(root) }

    def start(initializer, eager_load:)
      write_files(root, "config/initializers/treaty.rb" => initializer) if initializer

      run_ruby(script, root, eager_load.to_s).lines(chomp: true)
    end

    [true, false].each do |eager_load|
      describe "with eager_load = #{eager_load}" do
        it "stops it before contracts are loaded if config.version is wrong" do
          output = start("Treaty::Engine.configure { |config| config.version = 1 }", eager_load:)

          expect(output)
            .to eq(["Option 'version' of Treaty configuration must respond to 'call' or be nil, got: Integer"])
        end

        it "stops it before contracts are loaded if config.attribute_nesting_level is wrong" do
          output = start("Treaty::Engine.configure { |config| config.attribute_nesting_level = nil }", eager_load:)

          expect(output).to eq(
            ["Option 'attribute_nesting_level' of Treaty configuration must be a positive Integer, got: nil"]
          )
        end

        it "is used by contracts and requests if it is correct" do
          output = start(<<~RUBY, eager_load:)
            Treaty::Engine.configure do |config|
              config.version = ->(controller) { controller.request.headers["X-Api-Version"] }
              config.attribute_nesting_level = 6
            end
          RUBY
          started = ["Contract is loaded", "Application is started"]

          expect(output).to eq([*(eager_load ? started : started.reverse), '{"title":"Hello"}'])
        end
      end
    end

    context "without an initializer" do
      let(:contract) do
        <<~RUBY
          class Notes::CreateTreaty < Treaty::Action::Base
            version 1, default: true do
              response(200) { string :title }
              delegate_to -> { { title: "Default" } }
            end
          end
        RUBY
      end

      it "answers with the default version" do
        expect(start(nil, eager_load: true)).to eq(["Application is started", '{"title":"Default"}'])
      end
    end
  end

  context "when the application translates a text of the gem" do
    around do |example|
      file = File.expand_path("../support/locales/de.yml", __dir__)
      I18n.load_path << file
      I18n.reload!
      example.run
    ensure
      I18n.load_path.delete(file)
      I18n.reload!
    end

    it "answers with the translation" do
      build_contract(name: "Notes::CreateTreaty", request: proc { string :title, :required })
      define_controller("NotesController") do
        around_action { |_controller, action| I18n.with_locale(:de, &action) }

        treaty :create
      end

      send_note({ title: nil })

      expect(response).to(
        have_http_status(:unprocessable_content) &
        have_json_body(error: { message: "Das Feld 'title' fehlt" })
      )
    end
  end
end
