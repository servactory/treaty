# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Validators
          # Checks that the value has the type of the attribute. It runs for every attribute, the `type:` option is
          # needed only to give it a `message:`, which can stand there alone, or to name the class of an `object`.
          #
          # - `integer` - `Integer`
          # - `string` - `String`
          # - `boolean` - `true` or `false`
          # - `object` - `Hash`, in a response also an object with fields, such as a model
          # - `array` - `Array`, in a response also an object with the method `to_ary`, such as a relation of
          #   `ActiveRecord`, but not a `Set`
          # - `date` - `Date`, but not `DateTime`, which is its subclass
          # - `time` - `Time` or `ActiveSupport::TimeWithZone`
          # - `datetime` - `DateTime` or `ActiveSupport::TimeWithZone`, which is what `Time.current` returns
          #
          # With `type: Account` an `object` must be an `Account` or its subclass, and with `type: Hash` only a hash.
          # A module works as well: the object must include it. In a `request` only `Hash` and what is related to it,
          # such as its subclasses and `Enumerable`, are allowed. Other types take no class:
          # `boolean :paid, type: TrueClass` would look as if `false` were rejected.
          #
          # Nothing is converted here: `"1"` is not an `integer`, {Modifiers::CastModifier} is for that. `nil` is not
          # checked, {RequiredValidator} decides about it.
          #
          # @example
          #   integer :age
          #   object :address, type: { is: Hash, message: "Send an object" } do
          #     string :city
          #   end
          #
          #   # { "age": "30", "address": { "city": "Oslo" } }
          #   # raises Validation: Attribute 'age' must be an Integer, got String
          #
          #   # { "age": 30, "address": "Oslo" }
          #   # raises Validation: Send an object
          #
          # @example The class of an object that the service returns
          #   response 200 do
          #     object :account, type: Account do
          #       string :email
          #     end
          #   end
          #
          #   # the service returned { account: User.new }
          #   # raises Execution: Posts::ShowTreaty, version 1, response: Attribute 'account' must be Account, got User
          class TypeValidator < Treaty::Entity::Attribute::Option::Base
            CLASSES = {
              integer: [Integer],
              string: [String],
              boolean: [TrueClass, FalseClass],
              object: [Hash],
              array: [Array],
              date: [Date],
              time: [Time, ActiveSupport::TimeWithZone],
              datetime: [DateTime, ActiveSupport::TimeWithZone]
            }.freeze

            ALLOWED_TYPES = CLASSES.keys.freeze

            # A value of these classes is not an object with fields, although it has methods.
            WITHOUT_FIELDS = [
              NilClass, TrueClass, FalseClass, String, Symbol, Numeric, Date, Time, Module, Proc
            ].freeze
            private_constant :WITHOUT_FIELDS

            # @param type [Symbol] one of {ALLOWED_TYPES}
            # @param value [Object]
            # @return [Boolean] whether an attribute of this type accepts the value, `false` for `nil`
            def self.match?(type, value)
              return false if type == :date && value.is_a?(DateTime)

              CLASSES.fetch(type).any? { |expected| value.is_a?(expected) }
            end

            # @param value [Object]
            # @return [Boolean] whether the value is a hash or can be an object with fields, such as a model.
            #   An object with the method `to_ary` is neither.
            def self.fields?(value)
              case value
              when *WITHOUT_FIELDS then false
              else !value.respond_to?(:to_ary)
              end
            end

            # Is asked about values from the contract, while it is not known yet whose data they will meet. An `object`
            # and an `array` accept more on one side than on the other: also a model and a relation.
            #
            # @param type [Symbol] one of {ALLOWED_TYPES}
            # @param value [Object]
            # @return [Boolean] whether an attribute of this type can accept the value, `false` for `nil`
            def self.possible?(type, value)
              case type
              when :object then fields?(value)
              when :array then value.respond_to?(:to_ary)
              else match?(type, value)
              end
            end

            # @return [void]
            # @raise [Exceptions::Definition] if there is no such type, or if the option names another one than
            #   the attribute has
            def validate_schema!
              unless ALLOWED_TYPES.include?(@attribute_type)
                reject_declaration!(
                  "treaty.attributes.validators.type.unknown_type",
                  type: @attribute_type.to_s,
                  allowed: ALLOWED_TYPES.join(", ")
                )
              end

              return if @option_schema.nil? || option_value == @attribute_type
              return if @attribute_type == :object && object_class

              reject_conflict!
            end

            # @param value [Object]
            # @return [void]
            # @raise [Exceptions::Definition] if the value has another type
            def validate_default!(value)
              return if object_class ? value.is_a?(object_class) : self.class.possible?(@attribute_type, value)

              reject_declaration!(
                "treaty.attributes.modifiers.default.invalid_type",
                expected: (object_class || @attribute_type).to_s,
                type: text_of(value.class)
              )
            end

            # @param value [Object]
            # @param scope [Validation::Scope]
            # @return [void]
            # @raise [Exceptions::Base] if the value has another type
            def validate_value!(value, scope)
              return if value.nil?
              return validate_object!(value, scope) if @attribute_type == :object
              return if self.class.match?(@attribute_type, value)

              reject_mismatch!(value, scope)
            end

            # @return [Module, nil] the class or the module that `type:` names, `nil` if it names none
            def object_class
              option_value if option_value.is_a?(Module)
            end

            protected

            # In a text any hash is a `Hash`, but the class from `type:` is named exactly: its subclass is expected.
            #
            # @param details [Hash{Symbol => Object}]
            # @return [Hash{Symbol => Proc}]
            def texts_of(details)
              { **super, expected_type: ->(*) { expected_type.to_s } }
            end

            private

            # The type is already declared: `type:` can only repeat it or name the class of an `object`.
            def reject_conflict!
              named = option_value

              reject_declaration!(
                "treaty.attributes.validators.type.conflicting_type",
                declared: @attribute_type,
                # `inspect` of a model asks the database for its columns.
                value: named.is_a?(Module) ? named.to_s : named.inspect
              )
            end

            # The side says what an object is, and `type:` can ask for a class besides that.
            def validate_object!(value, scope)
              expected = object_class
              return if scope.object?(value) && (expected.nil? || value.is_a?(expected))
              return reject_mismatch!(value, scope) if expected_type == :object

              reject!(
                scope,
                "treaty.attributes.validators.type.mismatch.object_class",
                value:,
                expected_type:,
                actual_type: value.class
              )
            end

            # Every type has a text of its own in the locale file.
            def reject_mismatch!(value, scope)
              reject!(
                scope,
                "treaty.attributes.validators.type.mismatch.#{@attribute_type}",
                value:,
                expected_type:,
                actual_type: value.class
              )
            end

            # `:object` for `type: Hash` too: the usual text already says that a hash is expected.
            def expected_type
              object_class.nil? || object_class == Hash ? @attribute_type : object_class
            end
          end
        end
      end
    end
  end
end
