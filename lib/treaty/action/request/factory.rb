# frozen_string_literal: true

module Treaty
  module Action
    module Request
      # The `request` of one version: `self` in its block. Blocks and entities add their attributes to the same level,
      # and the entities do not change.
      #
      # @api private
      class Factory
        include Treaty::Entity::Attribute::DSL::Types

        # @return [Treaty::Entity::Attribute::Collection]
        attr_reader :collection_of_attributes

        # Starts without attributes. A version that declares none accepts any params, and its service gets `params: {}`.
        def initialize
          @collection_of_attributes = Treaty::Entity::Attribute::Collection.new
        end

        # Closes the side: nothing can be added to it, and it is ready for requests.
        #
        # @return [self]
        def freeze
          collection_of_attributes.freeze

          super
        end

        private

        # The class decides whether an attribute is required by default.
        def attribute_class
          Attribute::Attribute
        end

        # Also checks the classes that `type:` names, because a request carries only hashes.
        def declare(attribute)
          super
          validate_object_classes!([attribute])
        end

        # An entity may name a class for its response, so attributes of all levels are looked through. An attribute of
        # an entity does not know where the entity is used, that is why the path is put together here.
        def validate_object_classes!(attributes, path = nil)
          attributes.each do |attribute|
            place = attribute.name == :_self ? path : [path, attribute.name].compact.join(".")
            validate_object_class!(attribute.option_orchestrator.type.object_class, place)

            validate_object_classes!(attribute.collection_of_attributes, attribute.array? ? "#{place}[]" : place)
          end
        end

        # Classes related to `Hash` are fine: `Enumerable` accepts any hash, `ActiveSupport::HashWithIndifferentAccess`
        # those that come from a controller.
        def validate_object_class!(object_class, attribute)
          return if object_class.nil? || (object_class <=> Hash)

          raise Treaty::Exceptions::Definition,
                I18n.t("treaty.request.factory.object_class_not_supported", attribute:, type: object_class.to_s)
        end

        # Has a text of its own: an entity can stand right after `request`, without `use_entity`.
        def reject_entity_class!(**details)
          raise Treaty::Exceptions::Definition, I18n.t("treaty.request.factory.invalid_entity_class", **details)
        end
      end
    end
  end
end
