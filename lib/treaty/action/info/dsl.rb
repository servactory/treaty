# frozen_string_literal: true

module Treaty
  module Action
    module Info
      # Lets a contract describe itself, for example to build the documentation of an API from it.
      module DSL
        # @api private
        # @param base [Class]
        # @return [void]
        def self.included(base)
          base.extend(ClassMethods)
        end

        # What is available in the class of a contract.
        module ClassMethods
          # Describes the versions of the contract, see {Result#versions}. The service and the lambdas of attributes
          # are not called, those of `default:` and `deprecated` are.
          #
          # @return [Result]
          # @raise [Exceptions::Rejection] if such a lambda fails with an exception that has a status in Rails
          # @raise [Exceptions::Execution] if it fails otherwise
          # @raise [Exceptions::Definition] if `default:` returns neither `true` nor `false`, or if the block of
          #   `deprecated` calls a method that does not exist
          #
          # @example Versions that a client can use
          #   versions = Posts::CreateTreaty.info.versions.reject { |version| version[:deprecated] }
          #   versions.map { |version| version[:version] } # => ["2", "3"]
          def info
            builder = Builder.build(
              collection_of_versions:
            )

            Result.new(builder)
          end

          # Tells contracts and entities, which have this method too, from other classes. Treaty itself does not call
          # it. It is for tools that look through the classes of an application, such as Treaty Web.
          #
          # @return [Boolean] always `true`
          #
          # @example
          #   Posts::CreateTreaty.respond_to?(:treaty?) # => true
          #   String.respond_to?(:treaty?)              # => false
          def treaty?
            true
          end
        end
      end
    end
  end
end
