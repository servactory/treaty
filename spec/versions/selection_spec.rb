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

  ["1.0", "1.0.0", " 1 "].each do |requested|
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
end
