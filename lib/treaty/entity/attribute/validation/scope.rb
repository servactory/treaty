# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Validation
        # A place in the data: the root, an object or an element of an array. Options and lambdas learn from it what
        # surrounds the value, how to name it in an error and whose fault the error is.
        #
        # Both passes go through the same places. The first one opens them with {#nest}, the second one takes them from
        # {#nested}. What is known about a place, such as the result of a condition, is kept here and not by the
        # value: one object can stand in two places.
        #
        # A group, `object :_self` outside of an array, is not a place: its attributes stand where the group does.
        #
        # @api private
        class Scope
          # Stands for the value of an attribute that was not sent, unlike `nil`, which was sent as `null`.
          MISSING = Object.new.freeze

          # @return [Base]
          attr_reader :validation

          # @return [Fault]
          attr_reader :fault

          # @return [Object] what was sent for this place
          attr_reader :value

          # @return [Collection] the attributes that stand here
          attr_reader :collection

          # @return [Scope, nil] `nil` for the root
          attr_reader :parent

          # @return [Symbol, nil] the attribute whose value this is, `nil` for the root
          attr_reader :name

          # @return [Integer, nil] the position in the array, `nil` for the root and for an object
          attr_reader :index

          # @param validation [Base]
          # @param fault [Fault]
          # @param value [Object]
          # @param collection [Collection]
          # @param parent [Scope, nil]
          # @param name [Symbol, nil]
          # @param index [Integer, nil]
          def initialize(validation, fault, value, collection, parent: nil, name: nil, index: nil)
            @validation = validation
            @fault = fault
            @value = value
            @collection = collection
            @parent = parent
            @name = name
            @index = index
          end

          # @return [Scope]
          def root
            parent ? parent.root : self
          end

          # @return [Object] where the attributes of this place are read from
          def fields
            @fields ||= validation.fields_of(value, self)
          end

          # @param value [Object]
          # @return [Boolean] whether the attributes of an object can be read from the value
          def object?(value)
            validation.object?(value)
          end

          # @param attribute [Attribute::Base]
          # @return [Object] what was sent for the attribute or {MISSING}
          def read(attribute)
            unwrap(attribute, element?(attribute.name) ? value : validation.read(fields, attribute.name))
          end

          # @param attribute [Attribute::Base] an attribute with a name of its own, not `:_self` of an array
          # @return [Boolean] whether anything was sent for the attribute. It is not read.
          def sent?(attribute)
            validation.sent?(fields, attribute.name)
          end

          # @param attribute [Attribute::Base]
          # @param value [Object]
          # @return [Object] the value in the form in which an attribute of this type is checked
          def unwrap(attribute, value)
            case attribute.type
            when :object then validation.object_of(value)
            when :array then validation.array_of(value)
            else value
            end
          end

          # Opens the places inside the value of an attribute that has attributes of its own.
          #
          # @param attribute [Attribute::Base]
          # @param value [Object] an object or an array
          # @return [Scope, Array<Scope>] the place of the object or the places of the elements
          def nest(attribute, value)
            @nested ||= {}.compare_by_identity
            @nested[attribute] = attribute.array? ? elements_of(attribute, value) : place_of(attribute, value)
          end

          # @param attribute [Attribute::Base]
          # @return [Scope, Array<Scope>] what {#nest} returned
          def nested(attribute)
            @nested.fetch(attribute)
          end

          # @param attribute [Attribute::Base]
          # @return [Boolean] whether the condition of the attribute is met. The lambda runs once per place.
          # @raise [Exceptions::Base] if the lambda fails
          def included?(attribute)
            conditional = attribute.option_orchestrator.conditional
            return true if conditional.nil?

            @included ||= {}.compare_by_identity
            @included.fetch(attribute) { @included[attribute] = conditional.met?(self) }
          end

          # @return [Inputs] what lambdas of this place see
          def inputs
            @inputs ||= Inputs.new(self)
          end

          # @return [String, nil] such as `rows[1]`, `nil` for the root
          def path
            return if parent.nil?

            path = parent.path_to(name)
            index ? "#{path}[#{index}]" : path
          end

          # @param name [Symbol] an attribute of this place
          # @return [String] such as `rows[1].title`
          def path_to(name)
            return path if element?(name)

            [path, name].compact.join(".")
          end

          # Says in which element of an array the error is. The text an author writes in `message:` has no path.
          #
          # @param message [String]
          # @return [String] the text with the nearest array in front of it, the same text outside of arrays
          def locate(message)
            return parent ? parent.locate(message) : message if index.nil?

            I18n.t(
              "treaty.attributes.validators.nested.array.attribute_error",
              attribute: parent.path_to(name),
              index:,
              message:
            )
          end

          # The copy forgets the places that {#nest} has opened. It is made for the value of `default:` or `computed:`,
          # and the places inside of that value must not get among those of the value that was sent.
          #
          # @param exception [Class] a subclass of {Exceptions::Base}
          # @param wrapper [String] the key of the text around an error
          # @return [Scope] the same place, whose errors are the fault of someone else
          def with_fault(exception, wrapper)
            dup.tap { |scope| scope.fault = Fault.new(validation, exception, wrapper) }
          end

          protected

          # @param value [Fault] for the copy that {#with_fault} makes
          attr_writer :fault

          private

          # The copy starts without the places that {#nest} has opened.
          def initialize_copy(source)
            super
            @nested = nil
          end

          # The attribute `:_self` of an array has no name in the data: its value is the element itself.
          def element?(name)
            name == :_self && !collection.element.nil?
          end

          # An object has no index, unlike an element of an array.
          def place_of(attribute, value)
            self.class.new(
              validation, fault, value, attribute.collection_of_attributes,
              parent: self, name: attribute.name
            )
          end

          # An element declared as `:_self` is unwrapped when it is read, any other one is unwrapped here.
          def elements_of(attribute, values)
            collection = attribute.collection_of_attributes

            values.each_with_index.map do |value, index|
              value = validation.object_of(value) if collection.element.nil?

              self.class.new(validation, fault, value, collection, parent: self, name: attribute.name, index:)
            end
          end
        end
      end
    end
  end
end
