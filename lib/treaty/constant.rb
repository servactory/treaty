# frozen_string_literal: true

module Treaty
  # Finds a class of the application by its name. A class that does not exist is told apart from a class whose file
  # has a mistake.
  #
  # `safe_constantize` does not do that. It also returns `nil` if the file defines a class with another name, and if
  # the constant that the file lacks ends with the same name: `V2::CreateService` in the file of `V1::CreateService`.
  #
  # @api private
  module Constant
    NAME = /\A(::)?[[:upper:]][[:word:]]*(::[[:upper:]][[:word:]]*)*\z/
    private_constant :NAME

    # Any exception from the file of the constant passes through.
    #
    # @param name [String] any string, also one that cannot be the name of a constant
    # @return [Object, nil] the constant, or `nil` if nothing declares it
    #
    # @example
    #   Treaty::Constant.find("Posts::CreateTreaty") # => Posts::CreateTreaty
    #   Treaty::Constant.find("Posts::CreateTreat")  # => nil
    #   Treaty::Constant.find("posts-create")        # => nil
    def self.find(name)
      Object.const_get(name) if name.match?(NAME) && Object.const_defined?(name)
    end
  end
end
