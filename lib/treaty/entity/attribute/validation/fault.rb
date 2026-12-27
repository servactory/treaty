# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Validation
        # Who has to fix a value that does not match its attribute: the class of the exception and the text around
        # the usual one. Options raise their errors through it and do not know which side they check.
        #
        # @api private
        class Fault
          # @param validation [Base]
          # @param exception [Class] a subclass of {Exceptions::Base}
          # @param wrapper [String, nil] the key of a text that takes `message` and the names from {Base#contract}
          def initialize(validation, exception, wrapper = nil)
            @validation = validation
            @exception = exception
            @wrapper = wrapper
          end

          # @return [Boolean] whether the client sent the value and can send another one
          def client?
            @exception <= Treaty::Exceptions::Rejection
          end

          # @return [Boolean] whether the request can still be rejected. It can for the value of a `default:` too:
          #   the client did not send that value, but the service has not run yet.
          def refusal?
            @validation.fault.client?
          end

          # @param message [String]
          # @return [String]
          def text(message)
            return message if @wrapper.nil?

            I18n.t(@wrapper, **@validation.contract, message:)
          end

          # Runs the block, which calls a method of a value to compare it or to show it in a text. What the service,
          # `computed:` or `default:` returns can hold an object of the application whose method fails, so the block
          # goes through {Boundary}. The client sends plain data, and for them the block simply runs.
          #
          # @param scope [Scope] the place where the attribute stands
          # @param name [Symbol] the attribute
          # @param value [Object]
          # @param method [Symbol] what the block calls, for the text of the error
          # @yield
          # @return [Object] what the block returns
          # @raise [Exceptions::Base] what {Boundary} makes of the exception if the block fails. It can be a refusal
          #   only in a request.
          def guard(scope, name, value, method, &block)
            return yield if client?

            text = ->(exception:, **) { failure_text(scope.path_to(name), value.class.to_s, method.to_s, exception) }

            Treaty::Boundary.call(text, refusal: refusal?, &block)
          end

          # Called inside `rescue`, it keeps the rescued exception as `cause`.
          #
          # @param message [String]
          # @return [void] never returns
          # @raise [Exceptions::Base] always
          def reject!(message)
            raise @exception, text(message)
          end

          private

          def failure_text(attribute, class_name, field, exception)
            contract = @validation.contract

            I18n.t("treaty.response.data.field_error", **contract, attribute:, class_name:, field:, exception:)
          end
        end
      end
    end
  end
end
