# frozen_string_literal: true

module Treaty
  module Action
    module Info
      # Describes the versions of a contract as hashes. The attributes of both sides look as they do in the `info` of
      # an entity, see {Entity::Info::Builder}.
      #
      # @api private
      class Builder
        # @return [Array<Hash>] one for a version, in the order of declaration
        attr_reader :versions

        # @param (see #build)
        # @return (see #build)
        def self.build(...)
          new.build(...)
        end

        # Asks every version whether it is the default one and whether it is deprecated, so lambdas of versions are
        # called.
        #
        # @param collection_of_versions [Versions::Collection]
        # @return [self]
        # @raise [Exceptions::Base] the same error that a request gets if a lambda of a version fails
        def build(collection_of_versions:)
          build_all(
            versions: collection_of_versions
          )

          self
        end

        private

        # Sets {#versions}.
        def build_all(versions:)
          build_versions_with(
            collection: versions
          )
        end

        # Describes every version as a hash. The lambdas of `default:` and `deprecated` are called for it.
        def build_versions_with(collection:) # rubocop:disable Metrics/MethodLength
          @versions = collection.map do |version|
            {
              version: version.version.to_s,
              segments: version.version.segments,
              default: version.default_result,
              summary: version.summary_text,
              deprecated: version.deprecated_result,
              executor: build_executor_with(version),
              request: build_request_with(version),
              response: build_response_with(version)
            }
          end
        end

        # The service as the contract names it: a string or a symbol is not turned into a class.
        def build_executor_with(version)
          {
            executor: version.executor.executor,
            method: version.executor.method
          }
        end

        # Only the attributes: unlike a response, a request has no status.
        def build_request_with(version)
          build_attributes_structure(version.request_factory)
        end

        # The status as the contract has it, `201` or `:created`, and the attributes.
        def build_response_with(version)
          response_factory = version.response_factory
          {
            status: response_factory.status
          }.merge(build_attributes_structure(response_factory))
        end

        # The attributes of one side in the form that {Entity::Info::Builder} gives them.
        def build_attributes_structure(factory)
          {
            attributes: Treaty::Entity::Info::Builder.build(
              collection_of_attributes: factory.collection_of_attributes
            ).attributes
          }
        end
      end
    end
  end
end
