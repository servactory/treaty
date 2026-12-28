# frozen_string_literal: true

RSpec.describe Treaty::Configuration do
  describe "#validate!" do
    def validate(**settings)
      configuration = described_class.new
      settings.each { |name, value| configuration.public_send(:"#{name}=", value) }
      configuration.validate!
    end

    it "raises Definition for config.version that cannot be called" do
      expect { validate(version: "1") }.to raise_definition(
        "Option 'version' of Treaty configuration must respond to 'call' or be nil, got: String"
      )
    end

    it "accepts an object with the method call as config.version" do
      reader = Class.new { def call(_controller) = "1" }

      expect { validate(version: reader.new) }.not_to raise_error
    end

    [0, "5"].each do |value|
      it "raises Definition for config.attribute_nesting_level = #{value.inspect}" do
        expect { validate(attribute_nesting_level: value) }.to raise_definition(
          "Option 'attribute_nesting_level' of Treaty configuration must be a positive Integer, got: #{value.inspect}"
        )
      end
    end
  end
end
