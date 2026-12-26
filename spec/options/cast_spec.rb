# frozen_string_literal: true

RSpec.describe "The cast option" do # rubocop:disable RSpec/DescribeClass
  include_context "with different time zones"

  describe "forms" do
    describe "cast: type" do
      it_behaves_like "an option on every level", :string, { cast: :integer },
                      passes: { "42" => 42 }, rejects: ["not a number"], entity: true
    end

    describe "cast: { to: type }" do
      it_behaves_like "an option on every level", :string, { cast: { to: :integer } },
                      passes: { "42" => 42 }, rejects: ["not a number"]
    end
  end

  tokyo_time = Time.new(2025, 1, 15, 1, 30, 0, "+09:00")
  tokyo_datetime = DateTime.new(2025, 1, 15, 1, 30, 0, "+09:00")
  tokyo_time_with_zone = Time.utc(2025, 1, 15, 16, 30).in_time_zone("Asia/Tokyo")

  {
    %i[string string] => { " Hello " => " Hello " },
    %i[string integer] => {
      "42" => 42,
      "-5" => -5,
      "+5" => 5,
      " 42 " => 42
    },
    %i[string boolean] => {
      **%w[true TRUE True 1 yes YES Yes on ON On].to_h { |value| [value, true] },
      **%w[false FALSE False 0 no NO No off OFF Off].to_h { |value| [value, false] },
      " yes " => true
    },
    %i[string date] => {
      "2025-01-15" => Date.new(2025, 1, 15),
      "20250115" => Date.new(2025, 1, 15),
      "2025-W03-3" => Date.new(2025, 1, 15),
      "2025-015" => Date.new(2025, 1, 15)
    },
    %i[string time] => {
      "2025-01-15T10:30:00Z" => Time.utc(2025, 1, 15, 10, 30),
      "2025-01-15T19:30:00+09:00" => Time.utc(2025, 1, 15, 10, 30),
      "2025-01-15 10:30:00Z" => Time.utc(2025, 1, 15, 10, 30),
      "2025-01-15 10:30:00 UTC" => Time.utc(2025, 1, 15, 10, 30)
    },
    %i[string datetime] => {
      "2025-01-15T10:30:00Z" => DateTime.new(2025, 1, 15, 10, 30),
      "2025-01-15T19:30:00+09:00" => DateTime.new(2025, 1, 15, 10, 30),
      "2025-01-15 10:30:00Z" => DateTime.new(2025, 1, 15, 10, 30),
      "2025-01-15 10:30:00 UTC" => DateTime.new(2025, 1, 15, 10, 30)
    },
    %i[integer string] => { 42 => "42" },
    %i[integer integer] => { 42 => 42 },
    %i[integer boolean] => { 1 => true, 0 => false },
    %i[integer time] => { 1_736_937_000 => Time.utc(2025, 1, 15, 10, 30) },
    %i[integer datetime] => { 1_736_937_000 => DateTime.new(2025, 1, 15, 10, 30) },
    %i[boolean string] => { true => "true", false => "false" },
    %i[boolean integer] => { true => 1, false => 0 },
    %i[boolean boolean] => { true => true, false => false },
    %i[date string] => { Date.new(2025, 1, 15) => "2025-01-15" },
    %i[date date] => { Date.new(2025, 1, 15) => Date.new(2025, 1, 15) },
    %i[time string] => {
      tokyo_time => "2025-01-15T01:30:00+09:00",
      tokyo_time_with_zone => "2025-01-16T01:30:00+09:00"
    },
    %i[time integer] => { tokyo_time => 1_736_872_200 },
    %i[time date] => { tokyo_time => Date.new(2025, 1, 15), tokyo_time_with_zone => Date.new(2025, 1, 16) },
    %i[time time] => { tokyo_time => Time.utc(2025, 1, 14, 16, 30) },
    %i[time datetime] => {
      tokyo_time => DateTime.new(2025, 1, 14, 16, 30),
      tokyo_time_with_zone => DateTime.new(2025, 1, 15, 16, 30)
    },
    %i[datetime string] => { tokyo_datetime => "2025-01-15T01:30:00+09:00" },
    %i[datetime integer] => { tokyo_datetime => 1_736_872_200 },
    %i[datetime date] => { tokyo_datetime => Date.new(2025, 1, 15) },
    %i[datetime time] => { tokyo_datetime => Time.utc(2025, 1, 14, 16, 30) },
    %i[datetime datetime] => { tokyo_datetime => DateTime.new(2025, 1, 14, 16, 30) }
  }.each do |(from, to), values|
    describe "from #{from} to #{to}" do
      let(:declaration) { proc { attribute(:field, from, cast: to) } }

      values.each do |sent, received|
        it "gives the service #{received.inspect}, #{received.class}, for #{sent.inspect}" do
          expect(build_contract(request: declaration).request({ field: sent }))
            .to match(field: an_instance_of(received.class).and(eq(received)))
        end

        it "gives the client #{received.inspect}, #{received.class}, for #{sent.inspect}" do
          expect(build_contract(response: declaration).respond({ field: sent }))
            .to match(field: an_instance_of(received.class).and(eq(received)))
        end
      end
    end
  end

  {
    %i[time time] => tokyo_time,
    %i[time datetime] => tokyo_time,
    %i[datetime time] => tokyo_datetime,
    %i[datetime datetime] => tokyo_datetime
  }.each do |(from, to), value|
    it "keeps the offset of a value from #{from} to #{to}" do
      contract = build_contract(request: proc { attribute(:field, from, cast: to) })

      expect(contract.request({ field: value })[:field].iso8601).to eq("2025-01-15T01:30:00+09:00")
    end
  end

  describe "with a string that is neither true nor false" do
    it_behaves_like "an option on every level", :string, { cast: :boolean }, rejects: ["maybe"], levels: %i[root]
  end

  describe "with null" do
    it_behaves_like "an option on every level", :integer, { cast: :string, required: false }, passes: { nil => nil }
    it_behaves_like "an option on every level", :boolean, { cast: :integer, required: false },
                    passes: { nil => nil }, levels: %i[root]
  end

  describe "of a value whose own method raises" do
    it "rejects the request and keeps the error as the cause", :aggregate_failures do
      error = RuntimeError.new("Calendar is closed")
      broken = Object.new.tap { |object| object.define_singleton_method(:iso8601) { raise error } }
      contract = build_contract(request: proc { time :starts_at, transform: ->(**) { broken }, cast: :string })

      expect { contract.request({ starts_at: Time.utc(2025, 1, 15, 10, 30) }) }.to raise_error(
        an_instance_of(Treaty::Exceptions::Validation).and(having_attributes(cause: equal(error)))
      )
      expect(contract).not_to be_called
    end
  end

  describe "with a message" do
    it_behaves_like "an option on every level", :string, { cast: { to: :integer, message: "Enter a number" } },
                    rejects: ["ten"], message: "Enter a number"
  end
end
