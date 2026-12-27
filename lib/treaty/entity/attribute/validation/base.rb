# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Validation
        # Runs the data of one side of a contract through its attributes: first checks everything, then builds
        # the result. Because of this order a lambda does not see a wrong value of a checked attribute, wherever
        # the two stand.
        #
        # An attribute with a condition is checked after all attributes without one, since its lambda reads them.
        #
        # A subclass is a side. It says where the attributes and the data come from, whose fault wrong data is and
        # what happens to an attribute that was not sent. By default data are hashes. A side that reads other
        # objects redefines the methods from {#object?} to {#visible}.
        #
        # @abstract
        # @api private
        class Base
          # @return (see #validate!)
          # @raise (see #validate!)
          def self.validate!(...)
            new(...).validate!
          end

          # @param version_factory [Action::Versions::Factory]
          def initialize(version_factory:)
            @version_factory = version_factory
          end

          # Comparing a value, converting it or showing it in a text calls its methods. What the service or a lambda
          # returned can be an object of the application, and any of its methods can fail. All such failures go through
          # {Boundary} here, and so does a mistake in Treaty itself or in a translation of a text about an attribute.
          # A mistake in a translation of the texts that {Boundary} itself needs here, `data_error` and
          # `request_rejected` of `treaty.execution`, comes out as it is.
          #
          # @return [Hash{Symbol => Object}] a new hash with the declared attributes only
          # @raise [Exceptions::Base] if the data do not match the attributes or anything fails while they are checked
          def validate!
            result
          rescue StandardError => e
            # {Boundary} would take {Exceptions::Validation} for one that a nested contract raised.
            raise if fault.raises?(e)

            Treaty::Boundary.call(failure_text, refusal: fault.refusal?) { raise e }
          end

          # Runs the checks of the block and then those it postponed with {#defer}, in the order of declaration.
          #
          # A postponed attribute may hold others with conditions. They get a queue of their own, so they are checked
          # before the next postponed attribute, whose lambda may read them. The values of `default:` and `computed:`
          # are checked the same way while the result is being built.
          #
          # @yield
          # @return [void]
          # @raise [Exceptions::Base]
          def check
            outer = @deferred
            @deferred = queue = []
            yield
            queue.each { |validator, scope| check { validator.validate_deferred!(scope) } }
          ensure
            @deferred = outer
          end

          # Postpones an attribute with a condition until {#check} has run its block.
          #
          # @param validator [AttributeValidator, GroupValidator]
          # @param scope [Scope]
          # @return [void]
          def defer(validator, scope)
            @deferred << [validator, scope]
          end

          # @return [Hash{Symbol => String}] the class and the version of the contract for texts of errors
          def contract
            { treaty: @version_factory.treaty.to_s, version: @version_factory.version.to_s }
          end

          # @!method fault
          #   @abstract
          #   @return [Fault] who has to fix data that do not match the attributes

          # @!method missing_as_nil?
          #   @abstract
          #   @return [Boolean] whether an attribute that was not sent is `nil` in the result; otherwise it is left out

          # @param value [Object]
          # @return [Boolean] whether the attributes of an object can be read from the value
          def object?(value)
            value.is_a?(Hash)
          end

          # @param value [Object] what was sent for an object
          # @return [Object] params of a controller as a hash, any other value as it is
          def object_of(value)
            value.respond_to?(:to_unsafe_h) ? value.to_unsafe_h : value
          end

          # @param value [Object] what was sent for an array
          # @return [Object]
          def array_of(value)
            value
          end

          # @param value [Object] a value that {#object?} accepts
          # @param _scope [Scope] the place of the value
          # @return [Hash] what {#read} takes as `fields`
          def fields_of(value, _scope)
            value
          end

          # If a name is there as a string and as a symbol, the symbol wins.
          #
          # @param fields [Hash]
          # @param name [Symbol]
          # @return [Object] the value or {Scope::MISSING}
          def read(fields, name)
            fields.fetch(name) { fields.fetch(name.name, Scope::MISSING) }
          end

          # Asked where the value itself is not needed yet: a side for which reading has a cost can answer without it.
          #
          # @param fields [Hash]
          # @param name [Symbol]
          # @return [Boolean] whether there is a value to {#read}
          def sent?(fields, name)
            !read(fields, name).equal?(Scope::MISSING)
          end

          # Called when an attribute that is being checked was not sent.
          #
          # @param scope [Scope]
          # @param name [Symbol]
          # @return [void]
          def missing!(scope, name); end

          # The fields of the root as lambdas see them. Only the root gets symbols for keys, nested values stay as they
          # came: `symbolize_keys` of `HashWithIndifferentAccess` would turn them into plain hashes.
          #
          # A string with broken bytes, which JSON of a client can have as a key, is always left out: in UTF-8 Ruby
          # raises `EncodingError` instead of making a symbol of it, although in US-ASCII, for example, it makes one.
          #
          # @param fields [Hash]
          # @return [Hash, #key?, #fetch, #to_h]
          def visible(fields)
            strings, others = fields.partition { |name, _value| name.is_a?(String) }

            strings.select! { |name, _value| name.valid_encoding? }
            strings.to_h { |name, value| [name.to_sym, value] }.merge(others.to_h)
          end

          private

          # Without attributes the data are not read, and the result is `{}`.
          def result
            collection = collection_of_attributes
            return {} if collection.empty?

            scope = Scope.new(self, fault, data, collection)
            check { collection.validator.validate!(scope) }
            collection.transformer.transform(scope)
          end

          # A lambda for {Boundary.call}: the text is put together only if something fails.
          def failure_text
            ->(exception:, **) { I18n.t("treaty.execution.data_error", **contract, exception:) }
          end

          # @!method collection_of_attributes
          #   @abstract
          #   @return [Collection]

          # @!method data
          #   @abstract
          #   @return [Object] what was sent, a value that {#object?} accepts
        end
      end
    end
  end
end
