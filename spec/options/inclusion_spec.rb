# frozen_string_literal: true

RSpec.describe "The in option" do # rubocop:disable RSpec/DescribeClass
  describe "forms" do
    {
      "in: [...]" => { in: %w[draft published] },
      "in: { in: [...] }" => { in: { in: %w[draft published] } },
      "inclusion: { in: [...] }" => { inclusion: { in: %w[draft published] } }
    }.each do |form, options|
      describe form do
        it_behaves_like "an option on every level", :string, options,
                        passes: { "published" => "published" }, rejects: ["archived"], levels: %i[root]
      end
    end
  end

  describe "with a list of strings" do
    it_behaves_like "an option on every level", :string, { in: %w[draft published] },
                    passes: { "draft" => "draft", "published" => "published" }, rejects: %w[archived Draft]
    it_behaves_like "an option on every level", :string, { in: %w[draft published] },
                    passes: { "draft" => "draft" }, rejects: ["archived"], entity: true
  end

  describe "with a list of integers" do
    it_behaves_like "an option on every level", :integer, { in: [10, 2**64] },
                    passes: { 10 => 10, 2**64 => 2**64 }, rejects: [1, 11], levels: %i[root]
  end

  describe "with a list of true and false" do
    it_behaves_like "an option on every level", :boolean, { in: [true, false] },
                    passes: { true => true, false => false }, rejects: ["true", 1], levels: %i[root]
  end

  describe "with a list of true alone" do
    it_behaves_like "an option on every level", :boolean, { in: [true] },
                    passes: { true => true }, rejects: [false], levels: %i[root]
  end

  describe "with a list of values of several types" do
    it_behaves_like "an option on every level", :string, { in: ["draft", 1, true] },
                    passes: { "draft" => "draft" }, rejects: %w[1 true], levels: %i[root]
    it_behaves_like "an option on every level", :integer, { in: ["1", 2] },
                    passes: { 2 => 2 }, rejects: [1], levels: %i[root]
  end

  describe "with a list of dates" do
    it_behaves_like "an option on every level", :date, { in: [Date.new(2025, 1, 15)] },
                    passes: { Date.new(2025, 1, 15) => Date.new(2025, 1, 15) },
                    rejects: [Date.new(2025, 1, 16)], levels: %i[root]
  end

  describe "with a list of times" do
    it_behaves_like "an option on every level", :time, { in: [Time.utc(2025, 1, 15, 10, 30)] },
                    passes: {
                      Time.utc(2025, 1, 15, 10, 30) => Time.utc(2025, 1, 15, 10, 30),
                      Time.new(2025, 1, 15, 12, 30, 0, "+02:00") => Time.utc(2025, 1, 15, 10, 30)
                    },
                    rejects: [Time.utc(2025, 1, 15, 10, 31)], levels: %i[root]
    it_behaves_like "an option on every level", :datetime, { in: [DateTime.new(2025, 1, 15, 10, 30)] },
                    passes: { DateTime.new(2025, 1, 15, 10, 30) => DateTime.new(2025, 1, 15, 10, 30) },
                    rejects: [DateTime.new(2025, 1, 15, 10, 31)], levels: %i[root]
  end

  describe "of an optional attribute" do
    it_behaves_like "an option on every level", :string, { in: %w[draft published], required: false },
                    passes: { nil => nil }, rejects: [""]
  end

  %i[request response].each do |side|
    describe "on an attribute with a block in a #{side}" do
      let(:rejection) { side == :request ? :reject_request : :reject_response }

      it "compares a whole object, undeclared fields included", :aggregate_failures do
        declaration = proc { object(:range, in: [{ from: 1 }, { from: 5 }]) { integer :from } }

        expect(build_contract(side => declaration).through(side, { range: { from: 5 } })).to eq(range: { from: 5 })
        expect(build_contract(side => declaration)).to public_send(rejection, { range: { from: 2 } }).naming(:range)
        expect(build_contract(side => declaration))
          .to public_send(rejection, { range: { from: 1, to: 2 } }).naming(:range)
      end

      it "compares a whole array", :aggregate_failures do
        declaration = proc { array(:ids, in: [[1, 2], [3]]) { integer :_self } }

        expect(build_contract(side => declaration).through(side, { ids: [1, 2] })).to eq(ids: [1, 2])
        expect(build_contract(side => declaration)).to public_send(rejection, { ids: [1] })
          .with_message(a_string_ending_with("Attribute 'ids' must be one of: [1, 2], [3]. Got: '[1]'"))
      end
    end
  end
end
