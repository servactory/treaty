# frozen_string_literal: true

RSpec.describe Treaty::VERSION do
  it "is a version number in the form that RubyGems uses" do
    expect(Treaty::VERSION::STRING).to eq(Gem::Version.new(Treaty::VERSION::STRING).to_s).and(match(/\A\d+\.\d+\.\d+/))
  end
end
