# frozen_string_literal: true

RSpec.describe Treaty::VERSION do
  it "is a three-part release number with an optional prerelease part" do
    expect(Treaty::VERSION::STRING).to match(/\A\d+\.\d+\.\d+(\.\w+)?\z/)
  end
end
