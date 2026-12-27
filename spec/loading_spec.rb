# frozen_string_literal: true

RSpec.describe "Loading of the gem" do # rubocop:disable RSpec/DescribeClass
  it "adds the texts of the gem to the application", :aggregate_failures do
    expect(I18n.load_path).to include(File.expand_path("../config/locales/en.yml", __dir__))
    expect(I18n.t("treaty.versioning.resolver.version_not_found", version: "3"))
      .to eq("Version 3 not found in treaty definition")
  end

  it "loads every file and runs a contract with an entity in an application that has nothing but Rails" do
    expect(run_ruby(<<~RUBY)).to eq("Hello")
      require "rails"
      require "treaty"

      class Probe < Rails::Application
        config.eager_load = false
        config.logger = Logger.new(nil)
      end

      Probe.initialize!
      Zeitwerk::Loader.eager_load_namespace(Treaty)

      class PostEntity < Treaty::Entity::Base
        string :title, transform: ->(value:) { value.strip }
      end

      class PostTreaty < Treaty::Action::Base
        version 1 do
          response 200, PostEntity
          delegate_to -> { { title: " Hello " } }
        end
      end

      print PostTreaty.call!(version: "1", params: {}).data[:title]
    RUBY
  end

  describe "before Rails" do
    let(:script) do
      <<~RUBY
        require "treaty"
        require "action_controller/railtie"

        class Probe < Rails::Application
          config.eager_load = false
          config.logger = Logger.new(nil)
          config.secret_key_base = "secret"
        end

        Probe.initialize!
        Probe.routes.draw { get "notes", to: "notes#index" }

        module Notes
          class IndexTreaty < Treaty::Action::Base
            version 1, default: true do
              response(200) { string :title }
              delegate_to -> { { title: "Hello" } }
            end
          end
        end

        class NotesController < ActionController::API
          treaty :index
        end

        puts Rack::MockRequest.new(Probe).get("/notes").body
      RUBY
    end

    it "adds treaty to the controllers of the application" do
      expect(run_ruby(script)).to eq(%({"title":"Hello"}\n))
    end
  end
end
