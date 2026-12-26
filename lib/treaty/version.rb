# frozen_string_literal: true

module Treaty
  # The version of the gem. `STRING` is the whole of it, such as `"1.2.0.rc1"`, where `PRE` is `"rc1"`.
  module VERSION
    MAJOR = 0
    MINOR = 20
    PATCH = 0
    PRE = nil

    STRING = [MAJOR, MINOR, PATCH, PRE].compact.join(".")
  end
end
