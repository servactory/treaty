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

        # @param collection_of_versions [Versions::Collection]
        # @return [self]
        def build(collection_of_versions:)
          build_all(
            versions: collection_of_versions
          )

          self
        end

        private

        def build_all(versions:)
          build_versions_with(
            collection: versions
          )
        end

        def build_versions_with(collection:) # rubocop:disable Metrics/MethodLength
          @versions = collection.map do |version|
            gem_version = version.version.version
            {
              version: gem_version.version,
              segments: gem_version.segments,
              default: version.default_result,
              summary: version.summary_text,
              deprecated: version.deprecated_result,
              executor: build_executor_with(version),
              request: build_request_with(version),
              response: build_response_with(version)
            }
          end
        end

        def build_executor_with(version)
          {
            executor: version.executor.executor,
            method: version.executor.method
          }
        end

        def build_request_with(version)
          build_attributes_structure(version.request_factory)
        end

        def build_response_with(version)
          response_factory = version.response_factory
          {
            status: response_factory.status
          }.merge(build_attributes_structure(response_factory))
        end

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
