# frozen_string_literal: true

module Treaty
  module Action
    module Versions
      module Execution
        # Calls the service of a version once and passes it only the arguments it accepts.
        #
        # There are two: `params:`, which the contract has checked, and `inventory:`, if the controller provides
        # anything. A service of Servactory gets those that it has inputs for, see {Arguments} for the others. A method
        # with `(...)` accepts everything, even if the code it passes the arguments on to does not.
        #
        # A class named by a string or a symbol is looked up on every request, because Rails replaces it when its file
        # changes.
        #
        # @api private
        class Request
          # @param (see #initialize)
          # @return (see #execute!)
          # @raise (see #execute!)
          def self.execute!(...)
            new(...).execute!
          end

          # @param version_factory [Factory]
          # @param validated_params [Hash{Symbol => Object}]
          # @param inventory [Inventory::Collection, nil]
          # @param context [Object, nil] the controller, whose methods are sources of the inventory
          def initialize(version_factory:, validated_params:, inventory: nil, context: nil)
            @inventory = inventory
            @context = context
            @version_factory = version_factory
            @validated_params = validated_params
          end

          # @return [Object] what the service returned
          # @raise [Exceptions::Definition] if the class or its method does not exist, or if the name belongs to
          #   a constant that is not a class, a module or a lambda. A mistake inside of the file of the class is
          #   {Exceptions::Execution}.
          # @raise [Exceptions::Rejection] if the service refuses, or if it fails with an exception that has a status
          #   in Rails
          # @raise [Exceptions::Execution] if the service fails otherwise
          def execute!
            Treaty::Boundary.call(failure_text) { call_service(find_service(@version_factory.executor.executor)) }
          end

          private

          # Looks up a name, while a class, a module and a lambda are returned as they are.
          def find_service(executor)
            return executor if service?(executor)

            class_name = normalize_constant_name(executor)
            service = Treaty::Constant.find(class_name)
            return service if service?(service)

            reject!("treaty.execution.executor_not_found", class_name:) if service.nil?
            reject!("treaty.execution.executor_invalid_constant", name: class_name, type: service.class.to_s)
          end

          # An object with the method `call` is not a service, only a lambda, a class or a module is.
          def service?(value)
            value.is_a?(Proc) || value.is_a?(Module)
          end

          # Turns a path, such as `posts/create_service`, into the name of a class. Any other name stays as it is.
          def normalize_constant_name(name)
            string = name.to_s

            return string if string.include?("::")
            return string.split("/").map(&:camelize).join("::") if string.include?("/")

            string
          end

          # The method from `delegate_to` is not used for a lambda and for a service of Servactory.
          def call_service(service)
            return Treaty::Arguments.call(service, arguments) if service.is_a?(Proc)
            return call_servactory(service) if servactory?(service)

            method_name = @version_factory.executor.method
            return Treaty::Arguments.call(service, arguments, method_name) if service.respond_to?(method_name)

            reject!("treaty.execution.method_not_found", method: method_name.to_s, class_name: service.to_s)
          end

          # Asks the service itself, because Servactory may not be installed.
          def servactory?(service)
            service.respond_to?(:servactory?) && service.servactory?
          end

          # `call!` takes any hash, so its parameters do not show what the service accepts, and an argument without
          # an input is an error of Servactory.
          def call_servactory(service)
            Treaty::Arguments.call(service, arguments.slice(*service.info.inputs.keys), :call!)
          end

          # What the service is called with: `params:` and, if the controller provides something, `inventory:`.
          def arguments
            return { params: @validated_params } unless @inventory&.exists?

            { params: @validated_params, inventory: Treaty::Action::Executor::Inventory.new(@inventory, @context) }
          end

          # A lambda for {Boundary.call}: the text is put together only if something fails.
          def failure_text
            ->(exception:, **) { text_for("treaty.execution.service_error", exception:) }
          end

          # Raises {Exceptions::Definition} with the text under the key, which names the contract and the version.
          def reject!(key, **details)
            raise Treaty::Exceptions::Definition, text_for(key, **details)
          end

          # Unless the service is a lambda, the backtrace does not lead to the contract, so every text names it.
          def text_for(key, **details)
            I18n.t(key, treaty: @version_factory.treaty.to_s, version: @version_factory.version.to_s, **details)
          end
        end
      end
    end
  end
end
