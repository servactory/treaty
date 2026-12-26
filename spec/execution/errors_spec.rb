# frozen_string_literal: true

RSpec.describe "An error of a Servactory service" do # rubocop:disable RSpec/DescribeClass
  {
    Input: proc { input :limit, type: Integer },
    Internal: proc do
      internal :limit, type: Integer
      define_method(:call) { internals.limit = "ten" }
    end,
    Output: proc do
      output :data, type: Hash
      define_method(:call) { outputs.data = "text" }
    end
  }.each do |error_name, body|
    {
      Servactory::Base => Servactory::Exceptions.const_get(error_name),
      ApplicationService::Base => ApplicationService::Exceptions.const_get(error_name)
    }.each do |base, error_class|
      it "becomes Execution with #{error_class} in cause" do
        service = Class.new(base) do
          input :params, type: Hash, required: false, default: {}
          class_eval(&body)
        end

        expect { define_treaty_with_executor(service).call!(version: "1", params: {}) }.to raise_error(
          a_kind_of(Treaty::Exceptions::Execution).and(having_attributes(cause: an_instance_of(error_class)))
        )
      end
    end
  end
end
