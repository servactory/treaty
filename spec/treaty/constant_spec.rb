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

  [
    "Missing", "Treaty::Missing", "Missing::Base", "Treaty::String",
    "", "1", "posts-create", "create_service", "Treaty::1", "Treaty::", "Treaty::::Entity", " String", "String\n",
    "#<Class:0x01>::CreateTreaty"
  ].each do |name|
    it "returns nil for #{name.inspect}" do
      expect(described_class.find(name)).to be_nil
    end
  end
end
