# frozen_string_literal: true

RSpec::Matchers.define :be_uuid do
  match do |actual|
    actual.is_a?(String) && actual.match?(/\A\h{8}-\h{4}-\h{4}-\h{4}-\h{12}\z/)
  end
end

RSpec::Matchers.alias_matcher :a_uuid, :be_uuid
