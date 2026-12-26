# frozen_string_literal: true

RSpec.describe "Selection of a version" do # rubocop:disable RSpec/DescribeClass
  let(:treaty) do
    define_treaty do
      version 1 do
        request { string :unused, :optional }
        response(200) { string :answer }
        delegate_to ->(**) { { answer: "from version 1" } }
      end

      version 2, default: true do
        request { string :unused, :optional }
        response(200) { string :answer }
        delegate_to ->(**) { { answer: "from version 2" } }
      end
    end
  end

  ["1.0", "1.0.0", " 1 ", 1, 1.0, Gem::Version.new("1.0")].each do |requested|
    it "finds version 1 for #{requested.inspect}", :aggregate_failures do
      result = treaty.call!(version: requested, params: {})

      expect(result.data).to eq(answer: "from version 1")
      expect(result.version).to eq(Gem::Version.new("1"))
    end
  end

  ["1.0.0.rc1", "v1", "latest", "1..0", "1 0", "1\n2", "../1"].each do |requested|
    it "does not find a version for #{requested.inspect}" do
      expect { treaty.call!(version: requested, params: {}) }.to raise_error(Treaty::Exceptions::VersionNotFound)
    end
  end

  { "in UTF-8" => "1\xFF", "in a header" => "1\xFF".b }.each do |place, requested|
    it "does not find a version for bytes that are not a text #{place}" do
      expect { treaty.call!(version: requested, params: {}) }.to raise_with_status(
        Treaty::Exceptions::VersionNotFound, 404, "Version 1\uFFFD not found in treaty definition"
      )
    end
  end

  it "shows what the client asked for" do
    expect { treaty.call!(version: "3.0", params: {}) }.to raise_with_status(
      Treaty::Exceptions::VersionNotFound, 404, "Version 3.0 not found in treaty definition"
    )
  end

  it "keeps nothing in the memory of RubyGems, whatever clients send" do
    remembered = Gem::Version.class_variable_get(:@@all)
    treaty

    expect do
      1000.times do |number|
        treaty.call!(version: "7.#{number}", params: {})
      rescue Treaty::Exceptions::VersionNotFound
        next
      end
    end.not_to(change(remembered, :size))
  end
end
