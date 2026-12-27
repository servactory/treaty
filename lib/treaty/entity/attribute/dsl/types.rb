# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module DSL
        # The methods that declare attributes in an entity, in `request`, in `response` and in the block of an `object`
        # or an `array`. There is one for each type, `attribute` takes the type as an argument, and `use_entity` takes
        # the attributes of an entity.
        #
        # In the root, attributes and entities can be combined in any order. In the block of an `object` or an `array`
        # there are either attributes or entities, one or several.
        #
        # Whoever includes the module has `attribute_class` and `collection_of_attributes`.
        #
        # @example
        #   class PostEntity < Treaty::Entity::Base
        #     string :title
        #     datetime :published_at, :optional, cast: :string
        #
        #     object :author do
        #       string :name
        #     end
        #
        #     array :tags do
        #       string :_self
        #     end
        #   end
        module Types
          # A text. It accepts a `String`, but not a `Symbol`.
          #
          # @param name [Symbol] the key of the value in the data. `:_self` in an `array` stands for its element.
          # @param helpers [Array<Symbol>] `:required` or `:optional`. Without them an attribute is required in
          #   an entity and in `request`, and optional in `response`.
          # @param options [Hash] `required:`, `type:`, `in:`, `format:`, `transform:`, `cast:`, `computed:`,
          #   `default:`, `as:`, `if:` and `unless:`, see the classes in {Option}
          # @yield declares the attributes of an `object` or of the elements of an `array`. Other types take no block.
          # @return [void]
          #
          # @example
          #   string :title
          #   string :status, :optional, in: %w[draft published], default: "draft"
          def string(name, *helpers, **options, &block)
            attribute(name, :string, *helpers, **options, &block)
          end

          # A whole number. It accepts an `Integer`, but not `"1"` and not `1.0`.
          #
          # @param (see #string)
          # @return [void]
          #
          # @example
          #   integer :page, default: 1
          def integer(name, *helpers, **options, &block)
            attribute(name, :integer, *helpers, **options, &block)
          end

          # `true` or `false`. `false` fills a required attribute.
          #
          # @param (see #string)
          # @return [void]
          #
          # @example
          #   boolean :published
          def boolean(name, *helpers, **options, &block)
            attribute(name, :boolean, *helpers, **options, &block)
          end

          # A day. It accepts a `Date`, but not a `DateTime`. JSON has no dates: in a request declare a `string` with
          # `cast: :date`.
          #
          # @param (see #string)
          # @return [void]
          #
          # @example
          #   date :birthday, cast: :string
          def date(name, *helpers, **options, &block)
            attribute(name, :date, *helpers, **options, &block)
          end

          # A moment. It accepts a `Time` or an `ActiveSupport::TimeWithZone`. In a request declare a `string` with
          # `cast: :time`.
          #
          # @param (see #string)
          # @return [void]
          #
          # @example
          #   time :created_at
          def time(name, *helpers, **options, &block)
            attribute(name, :time, *helpers, **options, &block)
          end

          # A moment. It accepts a `DateTime` or an `ActiveSupport::TimeWithZone`, but not a `Time`. In a request
          # declare a `string` with `cast: :datetime`.
          #
          # @param (see #string)
          # @return [void]
          #
          # @example
          #   datetime :updated_at, cast: :string
          def datetime(name, *helpers, **options, &block)
            attribute(name, :datetime, *helpers, **options, &block)
          end

          # Attributes under one name. It accepts a `Hash` and, in a response, also an object with fields, such as
          # a model. Only the attributes from the block get through.
          #
          # An object without attributes is an error. To accept any hash as it is, write `type: Hash` and no block.
          #
          # `object :_self` outside of an `array` is a group: its attributes stand where the group does. It takes only
          # `required:`, `if:` and `unless:`.
          #
          # @param (see #string)
          # @yield (see #string)
          # @return [void]
          #
          # @example
          #   object :author do
          #     string :name
          #     string :email, format: :email
          #   end
          #
          # @example A group that is left out unless a condition is met
          #   object :_self, if: ->(plan:) { plan == "paid" } do
          #     string :card_number
          #   end
          def object(name, *helpers, **options, &block)
            attribute(name, :object, *helpers, **options, &block)
          end

          # A list. It accepts an `Array` and, in a response, also an object with the method `to_ary`, such as
          # a relation of `ActiveRecord`. A `Set` does not have it and is rejected.
          #
          # The block declares the element: one `:_self` for a value or attributes for an object, not both. `:_self`
          # takes no `as:`, `if:` and `unless:`. An array without a block is an error. For any hashes write
          # `object :_self, type: Hash` in the block.
          #
          # @param (see #string)
          # @yield (see #string)
          # @return [void]
          #
          # @example
          #   array :tags do
          #     string :_self
          #   end
          #
          #   array :comments do
          #     string :text
          #   end
          def array(name, *helpers, **options, &block)
            attribute(name, :array, *helpers, **options, &block)
          end

          # Declares an attribute whose type is known only when the declaration runs.
          #
          # @param name [Symbol]
          # @param type [Symbol] the name of one of the methods above
          # @param helpers [Array<Symbol>] see {#string}
          # @param options [Hash] see {#string}
          # @yield (see #string)
          # @return [void]
          # @raise [Exceptions::Definition] if there is no such type, if an option is declared incorrectly, if
          #   an `object` or an `array` has no attributes, if another type has a block, if the name is taken, or if
          #   the attribute is nested too deep
          #
          # @example
          #   { name: :string, age: :integer }.each { |name, type| attribute name, type }
          def attribute(name, type, *helpers, **options, &block)
            declare(attribute_class.new(collection_of_attributes, name, type, *helpers, **options, &block))
          end

          # Adds the attributes of an entity. They keep their options, also whether they are required. The entity does
          # not change.
          #
          # @param entity_class [Class] a subclass of {Entity::Base}
          # @return [void]
          # @raise [Exceptions::Definition] if it is not an entity or if its attributes cannot stand here: their names
          #   are taken or they are nested too deep
          #
          # @example
          #   request do
          #     use_entity PostEntity
          #     string :captcha
          #   end
          #
          #   response 200 do
          #     array(:posts) { use_entity PostEntity }
          #   end
          def use_entity(entity_class)
            unless entity_class.is_a?(Class) && entity_class < Treaty::Entity::Base
              reject_entity_class!(type: entity_class.class.to_s, value: entity_class.to_s)
            end

            entity_class.collection_of_attributes.each { |attribute| declare(attribute) }
          end

          private

          # Every attribute gets to its level through here, those of `use_entity` too.
          def declare(attribute)
            collection_of_attributes << attribute
          end

          # `request` and `response` have texts of their own.
          def reject_entity_class!(**details)
            raise Treaty::Exceptions::Definition, I18n.t("treaty.attributes.builder.invalid_entity_class", **details)
          end
        end
      end
    end
  end
end
