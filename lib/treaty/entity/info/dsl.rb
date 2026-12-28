# frozen_string_literal: true

module Treaty
  module Entity
    module Info
      # Lets an entity describe itself, for example to build the documentation of an API from it.
      module DSL
        # @api private
        # @param base [Class]
        # @return [void]
        def self.included(base)
          base.extend(ClassMethods)
        end

        # What is available in the class of an entity.
        module ClassMethods
          # Describes the attributes of the entity, see {Result#attributes}. Lambdas are not called.
          #
          # @return [Result]
          #
          # @example
          #   class PostEntity < Treaty::Entity::Base
          #     string :status, in: %w[draft published]
          #   end
          #
          #   PostEntity.info.attributes[:status]
          #   # => { type: :string,
          #   #      options: { inclusion: { in: ["draft", "published"], message: nil },
          #   #                 required: { is: true, message: nil } },
          #   #      attributes: {} }
          def info
            builder = Builder.build(
              collection_of_attributes:
            )

            Result.new(builder)
          end

          # Is for tools such as Treaty Web, see {Action::Info::DSL::ClassMethods#treaty?}.
          #
          # @return [Boolean] always `true`
          def treaty?
            true
          end
        end
      end
    end
  end
end
