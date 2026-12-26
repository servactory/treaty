# frozen_string_literal: true

# Checks one type of {TypeCatalog} on both sides of a contract.
RSpec.shared_examples "a type" do |type|
  entry = TypeCatalog.fetch(type)

  describe "in a request" do
    let(:required) { build_contract(request: TypeCatalog.declare(type, :required)) }
    let(:optional) { build_contract(request: TypeCatalog.declare(type, :optional)) }

    entry.valid.each do |value|
      it "passes #{value.inspect} to the service" do
        expect(required.request({ field: value })).to eq(field: value)
      end
    end

    entry.invalid.each do |value|
      it "rejects #{value.inspect}, #{value.class}" do
        expect(optional).to reject_request({ field: value }).naming(:field)
      end
    end

    it "rejects null if the attribute is required" do
      expect(required).to reject_request({ field: nil }).naming(:field)
    end

    it "passes null of an optional attribute as nil" do
      expect(optional.request({ field: nil })).to eq(field: nil)
    end

    it "does not pass an optional attribute that was not sent" do
      expect(optional.request({})).to eq({})
    end

    [entry.empty].compact.each do |value|
      it "rejects #{value.inspect} if the attribute is required" do
        expect(required).to reject_request({ field: value }).naming(:field)
      end
    end

    it "rejects a request without a required attribute" do
      expect(required).to reject_request({}).naming(:field)
    end
  end

  describe "in a response" do
    let(:required) { build_contract(response: TypeCatalog.declare(type, :required)) }
    let(:optional) { build_contract(response: TypeCatalog.declare(type, :optional)) }

    entry.valid.each do |value|
      it "returns #{value.inspect} to the client" do
        expect(required.respond({ field: value })).to eq(field: value)
      end
    end

    entry.invalid.each do |value|
      it "rejects #{value.inspect}, #{value.class}" do
        expect(optional).to reject_response({ field: value }).naming(:field)
      end
    end

    it "rejects nil if the attribute is required" do
      expect(required).to reject_response({ field: nil }).naming(:field)
    end

    it "returns nil of an optional attribute" do
      expect(optional.respond({ field: nil })).to eq(field: nil)
    end

    [entry.empty].compact.each do |value|
      it "rejects #{value.inspect} if the attribute is required" do
        expect(required).to reject_response({ field: value }).naming(:field)
      end
    end

    it "rejects data without a required attribute" do
      expect(required).to reject_response({}).naming(:field)
    end

    it "returns nil if the service leaves an optional attribute out" do
      expect(optional.respond({})).to eq(field: nil)
    end
  end
end
