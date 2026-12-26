# frozen_string_literal: true

RSpec.describe "Configuration of an application" do
  let(:app) { build_app { post "notes", to: "notes#create" } }

  def send_note(params)
    post "/notes", params:, as: :json, headers: version_header("1")
  end

  context "when config.version returns nil" do
    around do |example|
      version = Treaty::Engine.config.treaty.version
      Treaty::Engine.configure { |config| config.version = ->(_controller) {} }
      example.run
    ensure
      Treaty::Engine.configure { |config| config.version = version }
    end

    it "answers with the default version" do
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

      send_note({ title: "Hello" })

      expect(response).to have_http_status(:ok) & have_json_body(version: 2)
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
