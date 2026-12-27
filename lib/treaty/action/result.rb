# frozen_string_literal: true

module Treaty
  module Action
    # What `call!` of a contract returns: everything a controller needs for the answer.
    #
    # @example
    #   result = Posts::CreateTreaty.call!(version: "1", params: { post: { title: "Hello" } })
    #
    #   result.data         # => { post: { id: "1", title: "Hello" } }
    #   result.status       # => 201
    #   result.version.to_s # => "1"
    #   result.version >= Gem::Version.new("2") # => false
    class Result
      # @return [Hash{Symbol => Object}] the attributes from the `response` block, `{}` if it declares none
      attr_reader :data

      # @return [Integer, Symbol] the status as it is written in the contract: `201` or `:created`
      attr_reader :status

      # @return [Gem::Version] the version that answered, also if the request named none
      attr_reader :version

      # @param data [Hash{Symbol => Object}]
      # @param status [Integer, Symbol]
      # @param version [Gem::Version]
      def initialize(data:, status:, version:)
        @data = data
        @status = status
        @version = version
      end

      # Shows the data too: a log with the result has everything the client gets.
      #
      # @return [String]
      def inspect
        "#<#{self.class.name} #{draw_result}>"
      end

      private

      # What {#inspect} shows after the name of the class.
      def draw_result
        "@data=#{@data.inspect}, @status=#{@status.inspect}, @version=#{@version.inspect}"
      end
    end
  end
end
