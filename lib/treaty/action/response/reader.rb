# frozen_string_literal: true

module Treaty
  module Action
    module Response
      # The declared fields of one object that the service returned: a model, a `Struct`, a `Data` or any other object
      # with methods for its fields.
      #
      # Names come only from the contract, but a contract can name anything, and reading a field calls a method.
      # So an object has a field in these cases only:
      #
      # - it is an attribute of a record
      # - it is a public method, unless the object gets it from `Object`, `Struct`, `Data`, `OpenStruct`,
      #   `SimpleDelegator`, `ActiveRecord::Base` or a module inside of them: `count` of a `Struct` and `errors` of
      #   a record are fields only if they are redefined, for example by a member of the `Struct`
      # - the object answers for it through `respond_to_missing?`
      #
      # The names of public methods of `ActiveRecord::Persistence`, such as `destroy`, `save` and `touch`, have
      # a stricter rule, since most of them change the record. A record has such a field only if it is an attribute:
      # a method that the model or a gem redefines is still not one. An object that only answers for the name through
      # `respond_to_missing?` does not have it, since the call may reach a record. Any other object has it if it
      # defines the method itself, as a `Struct` with the member `destroy` does.
      #
      # A `Delegator` has the methods of its own class and the fields of the object inside of it. For the names of
      # `ActiveRecord::Persistence` only the object inside counts. `DelegateClass(Post)` defines every method of
      # `Post` anew, so `errors` is a field there.
      #
      # Other methods that change something are not recognized: `create_author`, which Rails defines for
      # an association, and `delete` of a `Pathname` are called if the contract declares fields with these names.
      #
      # @api private
      class Reader
        # Objects get methods from these classes and from the modules inside of them, such as `Enumerable` for `Struct`.
        FOUNDATIONS = [Object, Struct, Data, SimpleDelegator].freeze

        # The object can have others of its own: `method` may be one of its fields, and `respond_to?` of a record is
        # `false` for a column that the query left out.
        RESPOND_TO = Kernel.instance_method(:respond_to?)
        METHOD = Kernel.instance_method(:method)

        private_constant :FOUNDATIONS, :RESPOND_TO, :METHOD

        class << self
          # @param value [Object]
          # @return [Boolean] whether the value is an object with fields. A collection is not, nor is a hash.
          # @raise [StandardError] whatever `respond_to_missing?` of the value raises
          def readable?(value)
            target = target_of(value)

            !target.is_a?(Hash) && Treaty::Entity::Attribute::Option::Validators::TypeValidator.fields?(target)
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

        # Does not call the method of the field, but may call `respond_to_missing?` of the object.
        #
        # @param name [Symbol]
        # @return [Boolean] whether the field is declared and the object has it
        # @raise [Exceptions::Execution] if `respond_to_missing?` fails, also with `NoMethodError`: that does not mean
        #   that there is no field
        def key?(name)
          @present.fetch(name) do
            @present[name] = @scope.collection.names.include?(name) && guard(name) { field?(@object, name) }
          end
        end

        # Reads the field once, however often it is asked for.
        #
        # @param name [Symbol]
        # @yield if there is no such field, see {#key?}
        # @return [Object] the value or what the block returns
        # @raise [Exceptions::Execution] if the method fails
        def fetch(name)
          return yield unless key?(name)

          @values.fetch(name) { @values[name] = guard(name) { value_of(name) } }
        end

        # @return [Hash{Symbol => Object}] a new hash of the declared fields that the object has
        # @raise [Exceptions::Execution] if the method of one of them fails
        def to_h
          names = @scope.collection.names.select { |name| key?(name) }

          names.to_h { |name| [name, fetch(name)] }
        end

        # @return [String] the class of the object, for a `Delegator` that of the object inside of it
        def class_name
          self.class.target_of(@object).class.to_s
        end

        private

        # A `Delegator` also has the fields of the object inside of it.
        def field?(object, name)
          return true if attribute?(object, name) || method?(object, name)

          object.is_a?(Delegator) && field?(object.__getobj__, name)
        end

        # `id` is defined inside of `ActiveRecord::Base`, just like `destroy`, so its owner does not show that it is
        # an attribute. A column that only the query names, such as `COUNT(*) AS total`, has no method at all.
        def attribute?(object, name)
          record?(object) && (name == :id || object.has_attribute?(name)) && object.respond_to?(name)
        end

        # Whether the object answers to the name and the rules of {Reader} let it be a field.
        def method?(object, name)
          return false unless RESPOND_TO.bind_call(object, name)

          owner = METHOD.bind_call(object, name).owner
          # Ruby names an owner also if there is no such method and `respond_to_missing?` answers for it.
          return defined_by_application?(object, name, owner) if owner.public_method_defined?(name, false)

          !persistence?(name) && !object.is_a?(Delegator)
        end

        # `false` for a method from {#foundations} and, in a record or a `Delegator`, for any name like `destroy`.
        def defined_by_application?(object, name, owner)
          return false if persistence?(name) && (record?(object) || object.is_a?(Delegator))

          foundations.none? { |foundation| foundation <= owner }
        end

        # A query can give a column any name. With `title AS destroy` the record has the attribute `destroy`, but
        # the method still deletes the record.
        def value_of(name)
          target = self.class.target_of(@object)

          persistence?(name) && attribute?(target, name) ? target[name] : @object.public_send(name)
        end

        # Whether it is a public method of `ActiveRecord::Persistence`, such as `destroy`: these have a stricter rule.
        def persistence?(name)
          records? && ::ActiveRecord::Persistence.public_method_defined?(name)
        end

        # Can be asked in an application without `ActiveRecord` too.
        def record?(object)
          records? && object.is_a?(::ActiveRecord::Base)
        end

        # Until `ActiveRecord::Base` is loaded, there are no records. Naming it would load it, which fails in
        # an application without `config/database.yml`.
        def records?
          defined?(::ActiveRecord::Base) && !::ActiveRecord.autoload?(:Base)
        end

        # Asked for every object, not once for all: an application may load these classes later.
        def foundations
          @foundations ||= [
            *FOUNDATIONS,
            *(Object.const_get(:OpenStruct) if Object.const_defined?(:OpenStruct)),
            *(::ActiveRecord::Base if records?)
          ]
        end

        # The service has answered, so the client cannot fix anything: any error is {Exceptions::Execution}.
        def guard(name, &block)
          Treaty::Boundary.call(failure_text(name), refusal: false, &block)
        end

        # A lambda for {Boundary.call}: the text is put together only if something fails.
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
