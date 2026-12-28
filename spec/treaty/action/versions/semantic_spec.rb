# frozen_string_literal: true

RSpec.describe Treaty::Action::Versions::Semantic do
  it "is not remembered, unlike Gem::Version, whatever clients send" do
    expect(described_class.parse("7.1")).not_to equal(described_class.parse("7.1"))
  end
end
