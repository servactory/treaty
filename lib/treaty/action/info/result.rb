# frozen_string_literal: true

module Treaty
  module Action
    module Info
      # What `info` of a contract returns.
      class Result
        # The versions in the order of declaration, each a hash with these keys:
        #
        # - `:version` - the number as a string, such as `"1.0.0.rc1"`
        # - `:segments` - its parts, such as `[1, 0, 0, "rc", 1]`
        # - `:default` and `:deprecated` - `true` or `false`, at the moment of the call of `info`
        # - `:summary` - the text or `nil`
        # - `:executor` - `:executor`, the service as it is written in the contract, and `:method`
        # - `:request` - `:attributes`, the same as {Entity::Info::Result#attributes}
        # - `:response` - `:status` and `:attributes`
        #
        # @return [Array<Hash{Symbol => Object}>]
        attr_reader :versions

        # @param builder [Builder]
        def initialize(builder)
          @versions = builder.versions
        end
      end
    end
  end
end
