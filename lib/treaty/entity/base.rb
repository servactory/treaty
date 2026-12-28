# frozen_string_literal: true

module Treaty
  module Entity
    # Superclass of entities. An entity is a set of attributes with a name, to use in several contracts or in several
    # places of one. {Attribute::DSL::Types} lists the methods that declare attributes.
    #
    # Attributes of an entity are required unless they are declared `:optional`, in a response too.
    #
    # A subclass starts with the attributes the entity has at that moment. It can add others and declare an inherited
    # one again: the new declaration replaces the old one in the subclass only. A group, `object :_self`, is added to
    # the inherited ones, and an attribute inside of an inherited group cannot be replaced: the same name is an error,
    # unless both have `if:` or `unless:`.
    #
    # @example
    #   class PostEntity < Treaty::Entity::Base
    #     string :title
    #     string :summary, :optional
    #   end
    #
    #   class PublishedPostEntity < PostEntity
    #     string :summary
    #     datetime :published_at
    #   end
    #
    #   class Posts::CreateTreaty < Treaty::Action::Base
    #     version 1 do
    #       request { object(:post) { use_entity PostEntity } }
    #       response 201, PublishedPostEntity
    #       delegate_to Posts::CreateService
    #     end
    #   end
    class Base
      include Info::DSL
      include Attribute::DSL

      class << self
        private

        # The class decides whether an attribute is required by default.
        def attribute_class
          Attribute::Attribute
        end
      end
    end
  end
end
