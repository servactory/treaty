# frozen_string_literal: true

module Treaty
  module Entity
    module Attribute
      module Option
        module Conditionals
          # An option that decides whether the attribute takes part at all. An attribute that does not take part is not
          # checked, even if it is required, and its name is not in the result.
          #
          # The lambda gets the fields of the root and every object around the attribute under its name: `->(post:)`
          # inside of `object :post` takes the post. If two have the same name, the nearest one wins, and an element of
          # an array stands under the name of the array. The values are those that were sent, before `transform:`,
          # `cast:` and `default:`, together with undeclared ones. A declared field of the root that was not sent is
          # `nil`. `->(**attributes)` takes everything that was sent. The names in the root and those of the objects are
          # symbols, everything inside of a value is as it came.
          #
          # If the service returned an object and not a hash, the lambda gets only the declared fields of the root.
          #
          # Inside of an array name the arguments you need, `->(rows:)`. For `->(**attributes)` the whole root is copied
          # for every element, and how many keys it has is up to the client.
          #
          # The lambda runs once for a place in the data, after the attributes without a condition have been checked.
          # Any result but `nil` and `false` counts as true.
          #
          # A failed lambda raises {Exceptions::Execution}. In a request an exception that has a status in Rails, such
          # as `ActiveRecord::RecordNotFound`, raises {Exceptions::Rejection} with that status.
          #
          # @abstract
          class Base < Treaty::Entity::Attribute::Option::Base
            # @!method met?(scope)
            #   @abstract
            #   @param scope [Validation::Scope] the place where the attribute stands
            #   @return [Boolean] whether the attribute takes part
            #   @raise [Exceptions::Base] if the lambda fails

            protected

            # @param scope [Validation::Scope] the place where the attribute stands
            # @param key [String] the key of the text for a failed lambda
            # @return [Boolean] whether the lambda returned a true value
            # @raise [Exceptions::Base] if the lambda fails
            def truthy?(scope, key)
              result = run(scope, key, scope.inputs)

              !!result
            end
          end
        end
      end
    end
  end
end
