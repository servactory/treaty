# frozen_string_literal: true

# The kinds of services a contract can delegate to. Every kind runs the same block, so one example can go through
# all of them: a new kind is one entry in {EXECUTORS}.
#
# @example
#   service = ExecutorCatalog.build(:servactory) { |params, inventory| { id: params[:id], posts: inventory.posts } }
#
#   define_treaty_with_executor(service)
module ExecutorCatalog
  # One kind of service.
  #
  # @attr_reader [String] title the kind in words, for names of examples
  # @attr_reader [Proc] factory takes the block and returns the service that runs it
  Executor = Data.define(:title, :factory)

  EXECUTORS = {
    servactory: Executor.new(
      title: "a Servactory service",
      factory: lambda do |body|
        Class.new(ApplicationService::Base) do
          # Servactory takes an empty hash for a missing value, so a required input would reject empty params.
          input :params, type: Hash, required: false, default: {}
          input :inventory, type: Treaty::Action::Executor::Inventory, required: false

          output :data, type: Hash

          define_method(:call) { outputs.data = body.call(inputs.params, inputs.inventory) }
          private :call
        end
      end
    ),
    class: Executor.new(
      title: "a class",
      factory: lambda do |body|
        Class.new do
          define_singleton_method(:call) { |params:, inventory: nil| body.call(params, inventory) }
        end
      end
    ),
    lambda: Executor.new(
      title: "a lambda",
      factory: ->(body) { ->(params:, inventory: nil) { body.call(params, inventory) } }
    )
  }.freeze

  # @return [Array<Symbol>]
  def self.names
    EXECUTORS.keys
  end

  # @param name [Symbol]
  # @return [Executor]
  # @raise [KeyError] if there is no such kind
  def self.fetch(name)
    EXECUTORS.fetch(name)
  end

  # @param name [Symbol]
  # @yieldparam params [Hash]
  # @yieldparam inventory [Treaty::Action::Executor::Inventory, nil] `nil` if the contract does not pass it
  # @yieldreturn [Hash] what the service returns
  # @return [Class, Proc] a value for `delegate_to`
  # @raise (see .fetch)
  def self.build(name, &body)
    fetch(name).factory.call(body)
  end
end
