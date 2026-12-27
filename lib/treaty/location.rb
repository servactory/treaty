# frozen_string_literal: true

module Treaty
  # Finds the line of the application that called the gem, so that an error can name the place of a declaration.
  #
  # @api private
  module Location
    # Ruby 3.3 and 3.4 show their own methods written in Ruby, such as `Kernel#tap`, as lines of `<internal:kernel>`.
    SKIPPED = ["#{__dir__}/", "<internal:"].freeze
    private_constant :SKIPPED

    # @return [String] the first line of the stack outside of the gem, such as `/app/entities/post_entity.rb:4`
    def self.current
      Thread.each_caller_location do |location|
        # Code from `eval` and from `ruby -e` has no absolute path.
        path = location.absolute_path || location.path

        return "#{path}:#{location.lineno}" unless path.start_with?(*SKIPPED)
      end
    end
  end
end
