# frozen_string_literal: true

RSpec.describe Treaty::Constant do
  it "returns the constant with or without :: at the start", :aggregate_failures do
    expect(described_class.find("Treaty::Entity::Base")).to be(Treaty::Entity::Base)
    expect(described_class.find("::Treaty::Entity::Base")).to be(Treaty::Entity::Base)
  end

  it "returns a constant whose name is not in Latin letters" do
    treaty = stub_const("Посты::СоздатьTreaty", Class.new)

    expect(described_class.find("Посты::СоздатьTreaty")).to be(treaty)
  end

  ["Missing::Base", "Treaty::String", "", "posts-create", "Treaty::", "String\n"].each do |name|
    it "returns nil for #{name.inspect}" do
      expect(described_class.find(name)).to be_nil
    end
  end
end
