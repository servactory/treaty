# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::DSL::Types do
  TypeCatalog.types.each do |type|
    it "declares #{type} with a method of this name" do
      block = TypeCatalog.fetch(type).block

      expect(define_entity { public_send(type, :field, &block) }.info.attributes.dig(:field, :type)).to eq(type)
    end
  end
end
