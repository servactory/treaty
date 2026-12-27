# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Validation
        # Builds the hash of one level: of the root, of an object or of a group.
        #
        # Attributes may get the same name by `as:` as long as the condition of only one of them is met.
        #
        # @api private
        class NestedObjectTransformer
          # @param collection [Collection]
          def initialize(collection)
            @transformers = collection.map do |attribute|
              collection.group?(attribute) ? GroupTransformer.new(attribute) : AttributeTransformer.new(attribute)
            end
            @namesakes = collection.namesakes
          end

          # @param scope [Scope]
          # @param result [Hash] where to put the attributes
          # @return [Hash] `result`
          # @raise [Exceptions::Base]
          def transform(scope, result = {})
            @namesakes.each { |fields| validate_namesakes!(fields, scope) }
            @transformers.each { |transformer| transformer.transform(scope, result) }

            result
          end

          private

          # Rejects two attributes that get the same name in the result if the conditions of both are met.
          def validate_namesakes!(fields, scope)
            other, attribute = included_of(fields, scope)
            return if attribute.nil?

            raise Treaty::Exceptions::Definition,
                  I18n.t(
                    "treaty.attributes.errors.target_name_conflict",
                    **scope.validation.contract,
                    other: scope.path_to(other.name),
                    attribute: scope.path_to(attribute.name),
                    name: attribute.option_orchestrator.target_name
                  )
          end

          # A condition of a group around the attribute has to be met too.
          def included_of(fields, scope)
            fields.filter_map do |field, groups|
              field if [*groups, field].all? { |attribute| scope.included?(attribute) }
            end
          end
        end
      end
    end
  end
end
