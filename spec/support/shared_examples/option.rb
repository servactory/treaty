# frozen_string_literal: true

# Checks an option of one attribute in a request.
#
# `passes` maps the value that is sent to the value that the service receives, `rejects` lists the values that are
# rejected. {LevelCatalog::ABSENT} stands for no attribute at all. `as` is the name the value comes out under.
# `message` is a text that every rejection must contain. `level` is the place of the attribute in {LevelCatalog}.
#
# @example
#   it_behaves_like "an option", :string, { in: %w[a b] }, passes: { "a" => "a" }, rejects: ["c"]
#   it_behaves_like "an option", :string, { required: { is: true, message: "Enter a title" } },
#                   rejects: [""], message: "Enter a title"
RSpec.shared_examples "an option" do |type, options, passes: {}, rejects: [], as: nil, message: nil, level: :root|
  raise ArgumentError, "Nothing to check: pass `passes` or `rejects`" if passes.empty? && rejects.empty?

  let(:place) { LevelCatalog.fetch(level) }
  let(:contract) { build_contract(request: place.declare(type, **options, &TypeCatalog.fetch(type).block)) }

  passes.each do |sent, received|
    it "turns #{sent.inspect} into #{received.inspect}" do
      expect(contract.request(place.wrap(sent))).to eq(as ? place.wrap(received, as:) : place.wrap(received))
    end
  end

  rejects.each do |value|
    it "rejects #{value.inspect}" do
      rejection = reject_request(place.wrap(value))
      rejection = rejection.with_message(a_string_including(message)) if message

      expect(contract).to rejection
    end
  end
end

# Checks that an option does the same on every level of {LevelCatalog}. Takes what "an option" takes.
#
# @example
#   it_behaves_like "an option on every level", :string, { in: %w[a b] }, passes: { "a" => "a" }, rejects: ["c"]
#   it_behaves_like "an option on every level", :string, { as: :title },
#                   passes: { "a" => "a" }, as: :title, levels: %i[object element]
RSpec.shared_examples "an option on every level" do |type, options, levels: LevelCatalog.names, **expected|
  levels.each do |level|
    describe "in #{LevelCatalog.fetch(level).title}" do
      it_behaves_like "an option", type, options, level:, **expected
    end
  end
end
