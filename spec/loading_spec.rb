# frozen_string_literal: true

RSpec.describe "Loading of the gem" do # rubocop:disable RSpec/DescribeClass
  it "adds the texts of the gem to the application", :aggregate_failures do
    expect(I18n.load_path).to include(File.expand_path("../config/locales/en.yml", __dir__))
    expect(I18n.t("treaty.versioning.resolver.version_not_found", version: "3"))
      .to eq("Version 3 not found in treaty definition")
  end

  it "loads every file in a process that has only Rails" do
    output = run_ruby(<<~RUBY)
      require "rails"
      require "treaty"

      Zeitwerk::Loader.eager_load_namespace(Treaty)
      puts Treaty::Action::Versions::Collection.name, Treaty::VERSION::STRING
    RUBY

    expect(output.lines(chomp: true)).to eq(["Treaty::Action::Versions::Collection", Treaty::VERSION::STRING])
  end

  it "runs a contract with an entity in a process where Rails is loaded and no application is started" do
    output = run_ruby(<<~RUBY)
      require "rails/all"
      require "treaty"

      class PostEntity < Treaty::Entity::Base
        string :title, :required, transform: ->(value:) { value.strip }
        string :status, in: %w[draft published], default: "draft"
      end

      class PostTreaty < Treaty::Action::Base
        version 1 do
          request PostEntity
          response 200, PostEntity
          delegate_to ->(params:) { params }
        end
      end

      print PostTreaty.call!(version: "1", params: { title: " Hello " }).data.values.join(",")
    RUBY

    expect(output).to eq("Hello,draft")
  end

  it "runs an entity in a script that requires nothing but the gem" do
    output = run_ruby(<<~RUBY)
      require "treaty"

      class PostEntity < Treaty::Entity::Base
        string :title
      end

      class PostTreaty < Treaty::Action::Base
        version 1, default: true do
          request PostEntity
          response 200, PostEntity
          delegate_to ->(params:) { params }
        end
      end

      puts PostEntity.info.attributes.keys.inspect
      puts PostTreaty.call!(version: nil, params: { title: "Hello" }).data[:title]
    RUBY

    expect(output.lines(chomp: true)).to eq(["[:title]", "Hello"])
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
