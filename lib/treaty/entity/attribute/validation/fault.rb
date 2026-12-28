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

          # @param error [Exception]
          # @return [Boolean] whether {#reject!} raises exceptions of this class
          def raises?(error)
            error.is_a?(@exception)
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

          # A rejection of what the client sent always keeps the rescued exception as `cause`. Whether any other error
          # keeps it, {Boundary.break!} decides.
          #
          # @param message [String]
          # @param error [Exception, nil] the rescued exception. It has to be passed: without it there is no `cause`,
          #   even inside `rescue`.
          # @return [void] never returns
          # @raise [Exceptions::Base] always
          def reject!(message, error = nil)
            text = text(message)
            raise @exception, text, cause: error if client?

            Treaty::Boundary.break!(error, as: @exception) do |exception: nil, **|
              exception ? Treaty::Boundary.append(text, exception) : text
            end
          end
        end
      end
    end
  end
end
