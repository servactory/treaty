# frozen_string_literal: true

# Checks one type of {TypeCatalog} in a request.
RSpec.shared_examples "a type" do |type|
  entry = TypeCatalog.fetch(type)

  let(:contract) { build_contract(request: TypeCatalog.declare(type)) }

  entry.valid.each do |value|
    it "passes #{value.inspect} to the service" do
      expect(contract.request({ field: value })).to eq(field: value)
    end
  end

  entry.invalid.each do |value|
    it "rejects #{value.inspect}, #{value.class}" do
      expect(contract).to reject_request({ field: value })
        .with_message("Attribute 'field' must be #{TypeCatalog.fetch(type).name}, got #{value.class}")
    end
  end
end
