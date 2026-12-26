# frozen_string_literal: true

# Checks that an option does the same on every level of {LevelCatalog} and on both sides of a contract.
#
# `passes` maps the value that is sent to the value that comes out, `rejects` lists the values that are rejected.
# {LevelCatalog::ABSENT} stands for no attribute at all. `as` is the name the value comes out under.
#
# @example
#   it_behaves_like "an option on every level", :string, { in: %w[a b] }, passes: { "a" => "a" }, rejects: ["c"]
#   it_behaves_like "an option on every level", :string, { as: :title },
#                   passes: { "a" => "a" }, as: :title, levels: %i[object element]
RSpec.shared_examples "an option on every level" do |type, options, passes: {}, rejects: [], as: nil,
                                                     levels: LevelCatalog.names, sides: %i[request response]|
  raise ArgumentError, "Nothing to check: pass `passes` or `rejects`" if passes.empty? && rejects.empty?

  levels.product(sides).each do |level_name, side|
    context "with the attribute in #{LevelCatalog.fetch(level_name).title} of a #{side}" do
      let(:level) { LevelCatalog.fetch(level_name) }
      let(:contract) { build_contract(side => level.declare(type, **options, &TypeCatalog.fetch(type).block)) }

      passes.each do |sent, received|
        it "turns #{sent.inspect} into #{received.inspect}" do
          actual = side == :request ? contract.request(level.wrap(sent)) : contract.respond(level.wrap(sent))

          expect(actual).to eq(as ? level.wrap(received, as:) : level.wrap(received))
        end
      end

      rejects.each do |value|
        it "rejects #{value.inspect}" do
          rejection = side == :request ? reject_request(level.wrap(value)) : reject_response(level.wrap(value))

          expect(contract).to rejection
        end
      end
    end
  end
end
