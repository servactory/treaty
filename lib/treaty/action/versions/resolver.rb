# frozen_string_literal: true

module Treaty
  module Action
    module Versions
      # Finds the version of a contract that a request asks for.
      #
      # `nil` and a blank string stand for the default version. Anything else is compared as a version number,
      # not as text: "2", "2.0" and "2.0.0" are the same version. There is no nearest match: a request for
      # 2.0.1 does not get version 2.
      #
      # Lambdas are called only if the answer depends on them: `deprecated` of the version that was found, and
      # `default:` of all versions if the request names none. All, because two of them may be the default at once.
      #
      # @api private
      class Resolver
        # @param (see #initialize)
        # @return (see #resolve!)
        # @raise (see #resolve!)
        def self.resolve!(...)
          new(...).resolve!
        end

        # @param specified_version [String, Numeric, Gem::Version, nil] what `config.version` returned
        # @param collection_of_versions [Collection] versions of one contract
        def initialize(specified_version:, collection_of_versions:)
          @specified_version = specified_version.to_s
          @collection_of_versions = collection_of_versions
        end

        # @return [Factory]
        # @raise [Exceptions::SpecifiedVersionNotFound] if the request names no version and there is no default one
        # @raise [Exceptions::VersionNotFound] if the contract has no such version or the string is not a version
        # @raise [Exceptions::Deprecated] if the version is found but marked `deprecated`
        # @raise [Exceptions::Definition] if several versions are the default at this moment, if a lambda `default:`
        #   returns neither `true` nor `false`, or if the block of `deprecated` calls a method that does not exist
        # @raise [Exceptions::Execution] if a lambda of a version fails. If the exception has a status in Rails, it is
        #   {Exceptions::Rejection}.
        def resolve!
          determined_factory =
            if specified_version_blank?
              default_version_factory || raise_specified_version_not_found!
            else
              version_factory || raise_version_not_found!
            end

          raise_version_deprecated!(determined_factory) if determined_factory.deprecated_result

          determined_factory
        end

        private

        # Most clients write the number as the contract does. Then there is nothing to parse.
        def version_factory
          @collection_of_versions.find { |factory| factory.version.to_s == @specified_version } ||
            version_factory_by_number
        end

        # Finds version 1 for `"1.0"`, and nothing for a string that is not a version.
        def version_factory_by_number
          number = Semantic.parse(@specified_version)

          @collection_of_versions.find { |factory| factory.version == number }
        end

        # `nil` if no version is the default at this moment, while two of them are an error.
        def default_version_factory
          first, second = @collection_of_versions.select(&:default_result).to_a
          return first if second.nil?

          raise Treaty::Exceptions::Definition,
                I18n.t(
                  "treaty.versioning.factory.multiple_defaults",
                  treaty: first.treaty.to_s,
                  first: first.version.to_s,
                  second: second.version.to_s
                )
        end

        # Looks at bytes: a client can send some that are not valid UTF-8, and most methods of a string fail on them.
        def specified_version_blank?
          !@specified_version.b.match?(/\S/)
        end

        # Ruby takes `cause` from any `rescue` around the call of the contract, and `rescue_from` of the application
        # would answer for that exception. The refusals here therefore have none.
        def raise_specified_version_not_found!
          raise Treaty::Exceptions::SpecifiedVersionNotFound,
                I18n.t("treaty.versioning.resolver.specified_version_required"),
                cause: nil
        end

        # An application could not render the text of the error with the bytes of a header.
        def raise_version_not_found!
          raise Treaty::Exceptions::VersionNotFound,
                I18n.t(
                  "treaty.versioning.resolver.version_not_found",
                  version: Treaty::Text.utf8(@specified_version)
                ),
                cause: nil
        end

        # The contract has this version, but it is switched off at this moment.
        def raise_version_deprecated!(factory)
          raise Treaty::Exceptions::Deprecated,
                I18n.t(
                  "treaty.versioning.resolver.version_deprecated",
                  version: factory.version.to_s
                ),
                cause: nil
        end
      end
    end
  end
end
