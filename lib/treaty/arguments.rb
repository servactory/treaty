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
    NAMED = %i[keyreq key].freeze
    KEYWORDS = [*NAMED, :keyrest].freeze
    POSITIONAL = %i[req opt rest].freeze

    # Stands for the value of a keyword that is not passed.
    ABSENT = Object.new.freeze

    # The object can have a method of its own with this name: `method` may be one of its fields.
    METHOD = Kernel.instance_method(:method)

    private_constant :NAMED, :KEYWORDS, :POSITIONAL, :ABSENT, :METHOD

    class << self
      # A required keyword that is known but was not sent gets `nil`. An unknown one is not passed, so Ruby raises
      # its usual `ArgumentError`. An optional keyword is passed only if it was sent, otherwise its own default works.
      #
      # Only `**` and a positional argument need everything that was sent. For keywords nothing but their names is
      # asked for: a condition in an array runs for every element, and the client decides how much there is to go
      # through.
      #
      # @param callable [Proc, Method, Object] an object that responds to `method`
      # @param known [Hash, #key?, #fetch, #to_h] `key?` tells whether a name is known, `fetch` returns the value or
      #   yields if it was not sent, `to_h` returns everything that was sent. The code does not get this hash itself,
      #   only a copy.
      # @param method [Symbol]
      # @return [Object] what the call returns
      # @raise [ArgumentError] if the code requires an argument that is not known
      def call(callable, known, method = :call)
        parameters = parameters_of(callable, method)
        kinds = parameters.map(&:first)

        if kinds.intersect?(KEYWORDS)
          callable.public_send(method, **keywords_for(parameters, known))
        elsif kinds.intersect?(POSITIONAL)
          call_with_hash(callable, known.to_h, method)
        else
          callable.public_send(method)
        end
      end

      private

      # `Proc#call` and `Method#call` accept anything, the real parameters are those of the object itself.
      def parameters_of(callable, method)
        case callable
        when Proc, Method then callable.parameters
        else METHOD.bind_call(callable, method).parameters
        end
      end

      def keywords_for(parameters, known)
        named = named_keywords_for(parameters, known)

        parameters.any? { |kind, _name| kind == :keyrest } ? known.to_h.merge(named) : named
      end

      def named_keywords_for(parameters, known)
        parameters.each_with_object({}) do |(kind, name), keywords|
          next unless NAMED.include?(kind)

          value = known.fetch(name) { kind == :keyreq && known.key?(name) ? nil : ABSENT }
          keywords[name] = value unless ABSENT.equal?(value)
        end
      end

      # Ruby turns keywords into a new hash for a positional argument, while a delegator, whose method is known only
      # as `*args`, passes them on as keywords. Empty keywords would become no argument at all.
      def call_with_hash(callable, attributes, method)
        return callable.public_send(method, {}) if attributes.empty?

        callable.public_send(method, **attributes)
      end
    end
  end
end
