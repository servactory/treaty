# frozen_string_literal: true

module Treaty
  module Entity
    module Info
      # What `info` of an entity returns.
      class Result
        # The attributes by name, each a hash with these keys:
        #
        # - `:type` - such as `:string`
        # - `:options` - the options in their full form, `:required` among them even if the author did not write it.
        #   `in:` is there as `:inclusion`.
        # - `:attributes` - the attributes from the block, described the same way, `{}` without a block
        #
        # Groups, `object :_self`, stand together under `:_self`. If there are several, the options are those that are
        # the same in all.
        #
        # @return [Hash{Symbol => Hash}]
        attr_reader :attributes

        # @param builder [Builder]
        def initialize(builder)
          @attributes = builder.attributes
        end
      end
    end
  end
end
