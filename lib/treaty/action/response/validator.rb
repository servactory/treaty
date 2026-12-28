# frozen_string_literal: true

module Treaty
  module Action
    module Response
      # The side of the response: what the service returned is checked before the client gets it. The client cannot fix
      # it, so an error is {Exceptions::Execution} and names the contract, which its backtrace does not show.
      # An attribute the service left out is `nil`: the client gets every declared one.
      #
      # The data are what the method `data` of the result returns, if there is one, otherwise the result itself.
      # A model is never a wrapper: `data` is one of its fields, whether it is a column, an association or a method.
      #
      # The service can return objects in place of hashes, {Reader} reads their fields. A hash without a key means that
      # the service left it out, while an object without a field is an error: most likely the name is misspelled.
      #
      # @api private
      class Validator < Treaty::Entity::Attribute::Validation::Base
        # @param version_factory [Versions::Factory]
        # @param response_data [Object] what the service returned
        def initialize(version_factory:, response_data: {})
          super(version_factory:)
          @response_data = response_data
        end

        # @return [Treaty::Entity::Attribute::Validation::Fault]
        def fault
          @fault ||= Treaty::Entity::Attribute::Validation::Fault.new(
            self,
            Treaty::Exceptions::Execution,
            "treaty.response.data.attribute_error"
          )
        end

        # @return [Boolean]
        def missing_as_nil?
          true
        end

        # @param value [Object]
        # @return [Boolean] whether the value is a hash or an object with fields
        # @raise [Exceptions::Execution] if the object fails while it is asked
        def object?(value)
          super || ask { Reader.readable?(value) }
        end

        # @param (see Treaty::Entity::Attribute::Validation::Base#object_of)
        # @return (see Treaty::Entity::Attribute::Validation::Base#object_of)
        # @raise [Exceptions::Execution] if the object fails while it is asked
        def object_of(value)
          value.is_a?(Hash) || absent?(value) ? value : ask { super }
        end

        # Turns a collection, such as a relation of `ActiveRecord`, into an array. Both passes ask for it, and
        # a collection may load its elements anew every time, so the array is kept.
        #
        # @param value [Object]
        # @return [Object] an array, or the value itself if it is not a collection
        # @raise [Exceptions::Execution] if the value fails while it is asked or converted
        def array_of(value)
          return value if value.is_a?(Array) || absent?(value)

          @arrays ||= {}.compare_by_identity
          @arrays[value] ||= ask { Array.try_convert(value) if value.respond_to?(:to_ary) } || value
        end

        # @param value [Object] a value that {#object?} accepts
        # @param scope [Treaty::Entity::Attribute::Validation::Scope]
        # @return [Hash, Reader]
        def fields_of(value, scope)
          value.is_a?(Hash) ? value : Reader.new(value, scope)
        end

        # @param fields [Hash, Reader]
        # @param name [Symbol]
        # @return [Object] the value or {Treaty::Entity::Attribute::Validation::Scope::MISSING}
        # @raise [Exceptions::Execution] if the method of an object fails
        def read(fields, name)
          return super unless fields.is_a?(Reader)

          fields.fetch(name) { Treaty::Entity::Attribute::Validation::Scope::MISSING }
        end

        # @param fields [Hash, Reader]
        # @param name [Symbol]
        # @return [Boolean]
        def sent?(fields, name)
          fields.is_a?(Reader) ? fields.key?(name) : super
        end

        # @param scope [Treaty::Entity::Attribute::Validation::Scope]
        # @param name [Symbol]
        # @return [void]
        # @raise [Exceptions::Execution] if an object has no such field, whatever `:optional` and `default:` say
        def missing!(scope, name)
          fields = scope.fields
          return unless fields.is_a?(Reader)

          Treaty::Boundary.break! do
            I18n.t(
              "treaty.response.data.field_not_found",
              **contract,
              attribute: scope.path_to(name), class_name: fields.class_name, field: name.to_s
            )
          end
        end

        # An object shows lambdas only its declared fields, a hash everything.
        #
        # @param fields [Hash, Reader]
        # @return [Hash, Reader]
        def visible(fields)
          fields.is_a?(Reader) ? fields : super
        end

        private

        # `nil` counts as absent, just like a value that was left out.
        def absent?(value)
          value.nil? || Treaty::Entity::Attribute::Validation::Scope::MISSING.equal?(value)
        end

        # Runs a question to an object of the application, whose `respond_to_missing?` or `data` can fail.
        def ask(&block)
          text = ->(exception:, **) { I18n.t("treaty.execution.service_error", **contract, exception:) }

          Treaty::Boundary.call(text, refusal: false, &block)
        end

        # The attributes that this version declares for the side, an empty collection if there are none.
        def collection_of_attributes
          @version_factory.response_factory.collection_of_attributes
        end

        # What the service returned, or `data` of a wrapper. Only a hash or an object with fields is accepted.
        def data
          returned = ask { wrapper?(@response_data) ? @response_data.data : @response_data }
          data = object_of(returned)
          return data if object?(data)

          Treaty::Boundary.break! do
            I18n.t("treaty.response.data.invalid_type", **contract, type: returned.class.to_s)
          end
        end

        # Whether to take `data` of the result: a class with `attribute_names` is a model, where it is a field.
        def wrapper?(result)
          !Reader.target_of(result).class.respond_to?(:attribute_names) && result.respond_to?(:data)
        end
      end
    end
  end
end
