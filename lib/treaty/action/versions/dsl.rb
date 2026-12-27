# frozen_string_literal: true

module Treaty
  module Action
    module Versions
      # Lets a contract declare versions and answers `call!` with the one a request asks for.
      #
      # The versions stay on the class. If its file raises an error, Ruby keeps the class and, when it is needed again,
      # runs the whole file in it once more. So a version declared again on the same line takes the place of
      # the previous one, and the author sees the actual error every time. The price: `[1, 1].each { |n| version(n) }`
      # is not an error.
      module DSL
        # @api private
        # @param base [Class]
        # @return [void]
        def self.included(base)
          base.extend(ClassMethods)
          base.include(Workspace)
        end

        # What is available in the class of a contract.
        module ClassMethods
          private

          # Declares a version of the contract. The block says what the version accepts, what it returns and which
          # service does the work, see {Factory}. After the block the version does not change.
          #
          # Numbers are compared as versions: a request for `"1"`, `"1.0"` or `"1.0.0"` gets `version 1`.
          #
          # @param version [Integer, Float, String, Array] such as `1`, `"1.0.0.rc1"` or `[1, 0, 0, :rc1]`. Write 1.10
          #   as a string: the number `1.10` is `1.1`.
          # @param default [Boolean, Proc] whether the version answers requests that name none. A lambda is called on
          #   every such request, and only one version can be the default at that moment.
          # @yield declares the version
          # @return [void]
          # @raise [Exceptions::Definition] if the version is declared incorrectly, if the contract already has it or
          #   if another version has `default: true` too
          #
          # @example
          #   class Posts::CreateTreaty < ApplicationTreaty
          #     version 1 do
          #       deprecated true
          #       response 204
          #       delegate_to Posts::V1::CreateService
          #     end
          #
          #     version 2, default: true do
          #       request { string :title }
          #       response(201) { string :id }
          #       delegate_to Posts::V2::CreateService
          #     end
          #   end
          #
          # @!visibility public
          def version(version, default: false, &block)
            factory = Factory.new(treaty: self, version:, default:)

            factory.instance_eval(&block) if block
            factory.validate_after_block!

            declare_version(factory.freeze)
          end

          # Every class has its own, so a subclass starts without versions.
          def collection_of_versions
            @collection_of_versions ||= Collection.new
          end

          # Adds the version or puts it in the place of the one with the same number declared on the same line.
          def declare_version(factory)
            namesake = collection_of_versions.find { |declared| declared.version == factory.version }

            validate_namesake!(namesake, factory) if namesake
            validate_multiple_defaults!(namesake, factory) if factory.always_default?

            namesake ? collection_of_versions.replace(namesake, factory) : collection_of_versions << factory
          end

          # The same number is an error only if it comes from another line.
          def validate_namesake!(namesake, factory)
            return if namesake.location == factory.location

            raise Treaty::Exceptions::Definition,
                  I18n.t(
                    "treaty.versioning.factory.already_declared",
                    version: factory.version.to_s,
                    declared: namesake.version.to_s,
                    location: namesake.location
                  )
          end

          # Counts only `default: true`: what a lambda returns is known only on a request.
          def validate_multiple_defaults!(replaced, factory)
            default = collection_of_versions.find { |other| other.always_default? && !other.equal?(replaced) }
            return if default.nil?

            raise Treaty::Exceptions::Definition,
                  I18n.t(
                    "treaty.versioning.factory.multiple_defaults",
                    treaty: factory.treaty.to_s,
                    first: default.version.to_s,
                    second: factory.version.to_s
                  )
          end
        end
      end
    end
  end
end
