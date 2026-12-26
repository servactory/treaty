# frozen_string_literal: true

require "delegate"

module Treaty
  module Action
    module Response
      # The declared fields of one object that the service returned: a model, a `Struct`, a `Data` or any other object
      # with methods for its fields.
      #
      # Names come only from the contract, but a contract can name anything, and reading `destroy` of a record would
      # delete it. So an object has a field if it is an attribute of the record or if a public method of that name is
      # defined by the application. What an object gets from Ruby or Rails is not a field: `count` of a `Struct`, `hash`
      # of any object, `save` of a record.
      #
      # A `Delegator` has the fields of the object inside of it and those its own class defines.
      #
      # @api private
      class Reader
        WITHOUT_FIELDS = [
          Hash, NilClass, TrueClass, FalseClass, String, Symbol, Numeric, Date, Time, Module, Proc
        ].freeze

        # Objects get methods from these classes and from the modules inside of them, such as `Enumerable` for `Struct`.
        FOUNDATIONS = [Object, Struct, Data, SimpleDelegator].freeze
        # The same, but an application may not load them.
        OPTIONAL_FOUNDATIONS = %w[ActiveRecord::Base OpenStruct].freeze

        private_constant :WITHOUT_FIELDS, :FOUNDATIONS, :OPTIONAL_FOUNDATIONS

        class << self
          # @param value [Object]
          # @return [Boolean] whether the value is an object with fields. A collection is not, nor is a hash.
          def readable?(value)
            case target = target_of(value)
            when *WITHOUT_FIELDS then false
            else !target.respond_to?(:to_ary)
            end
          end

          # @param value [Object]
          # @return [Object] what is inside of a `Delegator`, any other value as it is
          def target_of(value)
            case value
            when Delegator then target_of(value.__getobj__)
            else value
            end
          end
        end

        # @param object [Object] a value that {.readable?} accepts
        # @param scope [Entity::Attribute::Validation::Scope] the place of the object
        def initialize(object, scope)
          @object = object
          @scope = scope
          @present = {}
          @values = {}
        end

        # @return [Array<Symbol>] the declared fields that the object has
        def keys
          @scope.collection.names.select { |name| key?(name) }
        end

        # Does not call the method of the field. It may call `respond_to_missing?` of the object, which can fail too.
        #
        # @param name [Symbol]
        # @return [Boolean] whether the field is declared and the object has it
        # @raise [Exceptions::Execution] if the object fails to answer
        def key?(name)
          @present.fetch(name) do
            @present[name] = @scope.collection.names.include?(name) && guard(name) { field?(@object, name) }
          end
        end

        # Reads the field once, however often it is asked for.
        #
        # @param name [Symbol] a field that {#key?} knows
        # @return [Object]
        # @raise [Exceptions::Execution] if the method fails
        def fetch(name)
          @values.fetch(name) { @values[name] = guard(name) { @object.public_send(name) } }
        end

        # @return [String] the class of the object, for a `Delegator` that of the object inside of it
        def class_name
          self.class.target_of(@object).class.to_s
        end

        private

        def field?(object, name)
          return true if attribute?(object, name) || defined_by_application?(object, name)

          object.is_a?(Delegator) && field?(object.__getobj__, name)
        end

        # `id` is defined inside of `ActiveRecord::Base`, just like `destroy`, so its owner does not show that it is
        # an attribute. A column that only the query names, such as `COUNT(*) AS total`, has no method at all.
        def attribute?(object, name)
          return false unless defined?(::ActiveRecord::Base) && object.is_a?(::ActiveRecord::Base)

          (name == :id || object.has_attribute?(name)) && object.respond_to?(name)
        end

        def defined_by_application?(object, name)
          owner = object.public_method(name).owner

          foundations.none? { |foundation| foundation <= owner } && !forwarded?(object, owner, name)
        rescue NameError
          # There is no such method, or it is not public.
          false
        end

        # Asked for every object, not once for all: an application may load these classes later.
        def foundations
          @foundations ||= begin
            loaded = OPTIONAL_FOUNDATIONS.select { |name| Object.const_defined?(name) }

            FOUNDATIONS + loaded.map { |name| Object.const_get(name) }
          end
        end

        # Ruby names the wrapper as the owner of a method that it only passes on. `SimpleDelegator` does it without
        # defining the method, `DelegateClass` defines them all in a direct subclass of `Delegator`.
        def forwarded?(object, owner, name)
          return false unless object.is_a?(Delegator)
          return true unless owner.public_method_defined?(name, false)

          owner.is_a?(Class) && owner.superclass == Delegator && object.__getobj__.respond_to?(name)
        end

        # The service has answered, so the client cannot fix anything: any error is {Exceptions::Execution}.
        def guard(name, &block)
          Treaty::Boundary.call(failure_text(name), refusal: false, &block)
        end

        def failure_text(name)
          lambda do |exception:, **|
            I18n.t(
              "treaty.response.data.field_error",
              **@scope.validation.contract,
              attribute: @scope.path_to(name),
              class_name:,
              field: name.to_s,
              exception:
            )
          end
        end
      end
    end
  end
end
