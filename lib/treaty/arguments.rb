# frozen_string_literal: true

module Treaty
  # Calls code of the application with the arguments it accepts, so that the author of a lambda or a service
  # names only what is needed.
  #
  # Keyword arguments are matched by name. Code without them that takes a positional argument gets everything
  # as one hash.
  #
  # @example
  #   known = { title: "Hello", page: 1 }
  #
  #   Treaty::Arguments.call(->(title:) { title }, known)           # => "Hello"
  #   Treaty::Arguments.call(->(**attributes) { attributes }, known) # => { title: "Hello", page: 1 }
  #   Treaty::Arguments.call(-> { :nothing }, known)                # => :nothing
  #
  # @api private
  module Arguments
    KEYWORDS = %i[keyreq key keyrest].freeze
    POSITIONAL = %i[req opt rest].freeze
    private_constant :KEYWORDS, :POSITIONAL

    class << self
      # A required keyword that is known but was not sent gets `nil`. An unknown one is not passed, so Ruby raises
      # its usual `ArgumentError`. An optional keyword is passed only if it was sent, otherwise its own default works.
      #
      # @param callable [Proc, Method, Object] an object that responds to `method`
      # @param known [Hash, #keys, #key?, #fetch] `keys` are the names that were sent, `key?` tells whether a name
      #   is known, `fetch` returns the value or `nil` if the name is known but was not sent
      # @param method [Symbol]
      # @return [Object] what the call returns
      # @raise [ArgumentError] if the code requires an argument that is not known
      def call(callable, known, method = :call)
        parameters = parameters_of(callable, method)
        kinds = parameters.map(&:first)

        if kinds.intersect?(KEYWORDS)
          callable.public_send(method, **keywords_for(parameters, known))
        elsif kinds.intersect?(POSITIONAL)
          call_with_hash(callable, read(known.keys, known), method)
        else
          callable.public_send(method)
        end
      end

      private

      # `Proc#call` and `Method#call` accept anything, the real parameters are those of the object itself.
      def parameters_of(callable, method)
        case callable
        when Proc, Method then callable.parameters
        else callable.method(method).parameters
        end
      end

      def keywords_for(parameters, known)
        sent = known.keys
        names = parameters.flat_map do |kind, name|
          case kind
          when :keyreq then known.key?(name) ? [name] : []
          when :key then sent & [name]
          when :keyrest then sent
          else []
          end
        end

        read(names, known)
      end

      def read(names, known)
        names.to_h { |name| [name, known.fetch(name)] }
      end

      # Ruby turns keywords into a hash for a positional argument, while a delegator, whose method is known only as
      # `*args`, passes them on as keywords. Empty keywords would become no argument at all.
      def call_with_hash(callable, attributes, method)
        return callable.public_send(method, attributes) if attributes.empty?

        callable.public_send(method, **attributes)
      end
    end
  end
end
