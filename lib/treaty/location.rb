# frozen_string_literal: true

module Treaty
  # Tells the lines of the gem from the lines of the application, so that an error can name a place where the author
  # of the application can change something.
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

        return "#{path}:#{location.lineno}" if outside?(path)
      end
    end

    # @param line [String] a path or a line of a backtrace, which starts with one
    # @return [Boolean] whether it belongs neither to the gem nor to Ruby itself
    def self.outside?(line)
      !line.start_with?(*SKIPPED)
    end
  end
end
