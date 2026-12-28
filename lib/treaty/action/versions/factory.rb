# frozen_string_literal: true

module Treaty
  module Action
    module Versions
      # One version of a contract: `self` in the block of `version`. After the block it is checked and frozen together
      # with everything that requests read from it, so requests in several threads share it safely.
      #
      # In the block there are `summary`, `deprecated`, `request`, `response` and `delegate_to`. The last two are
      # required.
      #
      # @example
      #   version 1, default: true do
      #     summary "The first version"
      #
      #     request do
      #       string :title
      #     end
      #
      #     response 201 do
      #       string :id
      #     end
      #
      #     delegate_to Posts::CreateService
      #   end
      class Factory
        # @api private
        # @return [Class] the contract this version belongs to
        attr_reader :treaty

        # @api private
        # @return [String] the file and the line of `version`
        attr_reader :location

        # @api private
        # @return [Semantic]
        attr_reader :version

        # @api private
        # @return [String, nil]
        attr_reader :summary_text

        # @api private
        # @return [Executor]
        attr_reader :executor

        # @api private
        # @return [Request::Factory] without attributes if the version has no `request`
        attr_reader :request_factory

        # @api private
        # @return [Response::Factory]
        attr_reader :response_factory

        # @api private
        # @param treaty [Class] the contract
        # @param version [Integer, Float, String, Array] see {DSL::ClassMethods#version}
        # @param default [Boolean, Proc]
        # @raise [Exceptions::Definition] if the number is not a version or `default` is of another type
        def initialize(treaty:, version:, default:)
          @treaty = treaty
          @location = Treaty::Location.current
          @version = Semantic.parse!(version)
          @default = default
          @request_factory = Request::Factory.new

          validate_default!(default) unless default.is_a?(Proc)
        end

        # @api private
        # @return [void]
        # @raise [Exceptions::Definition] if `response` or `delegate_to` is missing, or if the version is always
        #   the default one and always deprecated
        def validate_after_block!
          reject!("treaty.versioning.factory.response_missing") if @response_factory.nil?
          reject!("treaty.execution.executor_missing") if @executor.nil?
          reject!("treaty.versioning.factory.default_deprecated_conflict") if always_default? && @deprecated == true
        end

        # Closes the version. Both sides prepare the way through their attributes first, see
        # {Entity::Attribute::Collection#freeze}.
        #
        # @api private
        # @return [self]
        def freeze
          @request_factory.freeze
          @response_factory.freeze

          super
        end

        # @api private
        # @return [Boolean] whether the contract says `default: true`, not a lambda
        def always_default?
          @default == true
        end

        # Calls the lambda anew every time.
        #
        # @api private
        # @return [Boolean] whether this is the default version at this moment
        # @raise [Exceptions::Definition] if the lambda returns neither `true` nor `false`
        # @raise [Exceptions::Rejection] if the lambda fails with an exception that has a status in Rails
        # @raise [Exceptions::Execution] if the lambda fails otherwise
        def default_result
          evaluate("default", @default).tap { |result| validate_default!(result) }
        end

        # Calls the lambda anew every time. Whatever it returns counts as in `if`: `nil` and `false` mean no.
        #
        # @api private
        # @return [Boolean] whether the version is switched off at this moment
        # @raise [Exceptions::Definition] if the block calls a method that does not exist
        # @raise [Exceptions::Rejection] if the lambda fails with an exception that has a status in Rails
        # @raise [Exceptions::Execution] if the lambda fails otherwise
        def deprecated_result
          result = evaluate("deprecated", @deprecated)

          boolean?(result) ? result : !result.nil?
        end

        # Says what the version is for. The text is shown by `info` of the contract.
        #
        # @param text [String]
        # @return [void]
        # @raise [Exceptions::Definition] if the version already has one
        #
        # @example
        #   summary "Posts with tags"
        def summary(text)
          reject!("treaty.versioning.factory.multiple_options", option: "summary") unless @summary_text.nil?

          @summary_text = text.dup.freeze
        end

        # Switches the version off: a request for it raises {Exceptions::Deprecated}. A version that still works must
        # not have it.
        #
        # A block or a lambda is called on every request for this version, so the version can be switched off without
        # a restart. An expression, such as `deprecated ENV["V1_OFF"] == "true"`, is computed once, when the contract is
        # loaded.
        #
        # @param condition [Boolean, Proc, nil]
        # @yieldreturn [Boolean] whether the version is switched off, instead of `condition`
        # @return [void]
        # @raise [Exceptions::Definition] if there is neither a condition nor a block, if there are both, if
        #   the condition is of another type or if the version already has one
        #
        # @example
        #   deprecated true
        #
        # @example From a certain day
        #   deprecated { Date.current >= Date.new(2027, 1, 1) }
        def deprecated(condition = nil, &block)
          if !@deprecated.nil? || (block && !condition.nil?)
            reject!("treaty.versioning.factory.multiple_options", option: "deprecated")
          end

          condition = block if condition.nil?
          unless boolean?(condition) || condition.is_a?(Proc)
            reject!("treaty.versioning.factory.invalid_deprecated_option", type: condition.class.to_s)
          end

          @deprecated = condition
        end

        # Declares what the client sends. Only declared attributes reach the service. Without `request`, and with
        # an empty block, it gets `params: {}`.
        #
        # A controller passes all its `params`, so what comes from the route or from the query, such as `id`, is
        # declared here as well.
        #
        # An entity, a block and a second `request` add up.
        #
        # @param entity_class [Class, nil] a subclass of {Entity::Base}
        # @yield declares attributes, see {Entity::Attribute::DSL::Types}. They are required by default.
        # @return [void]
        # @raise [Exceptions::Definition] if it is not an entity or if an attribute is declared incorrectly
        #
        # @example
        #   request do
        #     string :title
        #     string :status, :optional, in: %w[draft published]
        #   end
        #
        #   request Posts::CreateEntity
        def request(entity_class = nil, &block)
          fill(@request_factory, entity_class, &block)
        end

        # Declares the status of the answer and what the client gets. Only declared attributes reach it. Without
        # attributes nothing is read from what the service returned.
        #
        # An entity, a block and a second `response` with the same status add up.
        #
        # @param status [Integer, Symbol] from 100 to 599 or a name that Rack knows, such as `:created`
        # @param entity_class [Class, nil] a subclass of {Entity::Base}
        # @yield declares attributes, see {Entity::Attribute::DSL::Types}. They are optional by default.
        # @return [void]
        # @raise [Exceptions::Definition] if there is no such status, if the version already has a `response` with
        #   another one, if it is not an entity or if an attribute is declared incorrectly
        #
        # @example
        #   response 201 do
        #     string :id
        #   end
        #
        #   response 200, Posts::ShowEntity
        #
        # @example An answer without a body
        #   response 204
        def response(status, entity_class = nil, &block)
          declared = Response::Factory.new(status)
          @response_factory ||= declared
          reject_second_status!(declared) unless declared.code == @response_factory.code

          fill(@response_factory, entity_class, &block)
        end

        # Names the service that does the work. It is called once and gets `params:` and `inventory:`, only those of
        # them that it accepts. `inventory:` is there if the controller provides anything. A method that takes one
        # positional argument or `*args` gets both as a hash.
        #
        # The answer is what the service returned. If the result has a method `data`, as a result of Servactory with
        # this output does, the answer is what this method returns. `data` of a model is one of its fields instead.
        #
        # A class named by a constant has to exist when the contract is loaded, otherwise Ruby raises `NameError`.
        # A class named by a string or a symbol is looked up only on a request, and so is the method in every form. If
        # one of them is missing, the request raises {Exceptions::Definition}.
        #
        # @param executor [Class, Module, String, Symbol, Proc, Hash] a string or a symbol is the name of a class or its
        #   path. A hash holds one service and the name of its method.
        # @param method [Symbol] the method of a class or a module. A service of Servactory always gets `call!`.
        # @return [void]
        # @raise [Exceptions::Definition] if the service is of another kind or if the version already has one
        #
        # @example
        #   delegate_to Posts::CreateService
        #   delegate_to Posts::CreateService => :perform
        #   delegate_to "posts/create_service"
        #   delegate_to ->(params:) { { id: SecureRandom.uuid, **params } }
        def delegate_to(executor, method = :call)
          reject!("treaty.versioning.factory.multiple_executors") unless @executor.nil?

          @executor = Executor.new(executor, method)
        end

        private

        # Adds an entity and a block to a side, each of them if it is given.
        def fill(side, entity_class, &block)
          side.use_entity(entity_class) unless entity_class.nil?
          side.instance_eval(&block) if block_given?
        end

        # Calls a lambda, any other value is returned as it is.
        def evaluate(option, value)
          return value unless value.is_a?(Proc)

          text = lambda do |exception:, **|
            I18n.t("treaty.versioning.factory.evaluation_error", option:, version: @version.to_s, exception:)
          end

          Treaty::Boundary.call(text) { value.call }
        end

        # `true` only for `true` and `false` themselves, not for `nil` or any other value.
        def boolean?(value)
          [true, false].include?(value)
        end

        # What a lambda returns is checked on a request, and the backtrace does not lead to the contract then. That is
        # why this text names the contract.
        def validate_default!(value)
          return if boolean?(value)

          reject!("treaty.versioning.factory.invalid_default_option", treaty: @treaty.to_s, type: value.class.to_s)
        end

        # The text shows both statuses as the contract has them.
        def reject_second_status!(declared)
          reject!(
            "treaty.versioning.factory.multiple_responses",
            first: @response_factory.status.inspect,
            second: declared.status.inspect
          )
        end

        # Raises {Exceptions::Definition} with the text under the key, which can name the version.
        def reject!(key, **details)
          raise Treaty::Exceptions::Definition, I18n.t(key, version: @version.to_s, **details)
        end

        # Raises {Exceptions::Definition} for any name. The text lists what the block takes.
        def method_missing(name, *, &_block)
          reject!("treaty.versioning.factory.unknown_method", method: name.to_s)
        end

        # `false` for any name: {#method_missing} only raises an error.
        def respond_to_missing?(name, *)
          super
        end
      end
    end
  end
end
