# frozen_string_literal: true

module Treaty
  module Entity
    module Info
      # Describes the attributes of one level as a hash: under every name its type, its options and the attributes from
      # its block. An entity and both sides of a version are described the same way.
      #
      # A name can be there several times: groups, `object :_self`, are all called `_self`, and one attribute can stand
      # in two of them. The hash has it once, with the attributes of all and with the options that are the same in all.
      # A condition of one group is therefore not shown as a condition of the others.
      #
      # @api private
      class Builder
        # @return [Hash{Symbol => Hash}] by name, each with `:type`, `:options` and `:attributes`
        attr_reader :attributes

        # @param (see #build)
        # @return (see #build)
        def self.build(...)
          new.build(...)
        end

        # @param collection_of_attributes [Attribute::Collection]
        # @return [self]
        def build(collection_of_attributes:)
          build_all(
            attributes: collection_of_attributes
          )

          self
        end

        private

        # Sets {#attributes}.
        def build_all(attributes:)
          @attributes = build_attributes_with(
            collection: attributes.to_a
          )
        end

        # Attributes with the same name become one entry, which has the attributes of all their blocks.
        def build_attributes_with(collection:)
          collection.group_by(&:name).transform_values do |namesakes|
            {
              type: namesakes.first.type,
              options: common_options_of(namesakes),
              attributes: build_attributes_with(
                collection: namesakes.flat_map { |attribute| attribute.collection_of_attributes.to_a }
              )
            }
          end
        end

        # A single attribute keeps all options, several only those that are the same in all of them.
        def common_options_of(attributes)
          first, *others = attributes.map(&:options)
          return first if others.empty?

          first.select { |name, option| others.all? { |options| options[name] == option } }.freeze
        end
      end
    end
  end
end
