# frozen_string_literal: true

RSpec.describe "The default version" do # rubocop:disable RSpec/DescribeClass
  let(:treaty) do
    define_treaty do
      [1, 2, 3].each do |number|
        version number, default: number == 2 do
          request { string :unused, :optional }
          response(200) { string :answer }
          delegate_to ->(**) { { answer: "from version #{number}" } }
        end
      end
    end
  end

  [nil, "  "].each do |requested|
    it "answers if the requested version is #{requested.inspect}", :aggregate_failures do
      result = treaty.call!(version: requested, params: {})

      expect(result.data).to eq(answer: "from version 2")
      expect(result.version).to eq(Gem::Version.new("2"))
    end
  end
end
