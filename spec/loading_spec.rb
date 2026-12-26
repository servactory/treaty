# frozen_string_literal: true

RSpec.describe "Loading of the gem" do # rubocop:disable RSpec/DescribeClass
  it "adds the texts of the gem to the application", :aggregate_failures do
    expect(I18n.load_path).to include(File.expand_path("../config/locales/en.yml", __dir__))
    expect(I18n.t("treaty.versioning.resolver.version_not_found", version: "3"))
      .to eq("Version 3 not found in treaty definition")
  end
end
