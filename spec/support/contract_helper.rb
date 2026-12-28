# frozen_string_literal: true

# Declares small contracts inside examples and shows what passes through them: what the service receives
# and what the client gets.
#
# A side of a contract is an entity or a block. Write the block as a `proc`: Treaty runs it with
# `instance_eval`, which a lambda without arguments rejects. `self` in it is not the example, so it does not
# see `let`: use local variables.
#
# @example
#   contract = build_contract(request: proc { string :title }, response: proc { string :id })
#
#   contract.request({ title: "Hello", admin: true }) # => { title: "Hello" }
#   contract.respond({ id: "1", secret: "x" })        # => { id: "1" }
module ContractHelper
  # A contract with one version, whose service returns what the example tells it to.
  class Contract
    # @return [Array<Hash>] `params` of every call of the service
    attr_reader :calls

    # @param treaty [Class] a subclass of {Treaty::Action::Base}
    # @param request [Proc, Class]
    # @param response [Proc, Class]
    # @param returns [Hash] what the service returns if the contract is not called through this object
    def initialize(treaty, request:, response:, returns: {})
      @treaty = treaty
      @returns = returns
      @calls = []

      declare(request, response, service)
    end

    # @param params [Hash] what the client sends
    # @param returns [Hash] what the service returns
    # @return [Treaty::Action::Result]
    def call(params: {}, returns: {})
      @returns = returns
      @treaty.call!(version: "1", params:)
    end

    # @param params [Hash] what the client sends
    # @return [Hash] what the service receives
    def request(params)
      call(params:)
      calls.last
    end

    # @param data [Hash] what the service returns
    # @return [Hash] what the client gets
    def respond(data)
      call(returns: data).data
    end

    # @param side [Symbol] `:request` or `:response`
    # @param data [Hash] what comes to this side
    # @return [Hash] what goes out of it
    def through(side, data)
      side == :request ? request(data) : respond(data)
    end

    # @return [Boolean]
    def called?
      calls.any?
    end

    private

    def service
      lambda do |params:|
        @calls << params
        @returns
      end
    end

    def declare(request_side, response_side, service)
      @treaty.class_eval do
        version 1 do
          request_side.is_a?(Class) ? request(request_side) : request(&request_side)
          response_side.is_a?(Class) ? response(200, response_side) : response(200, &response_side)
          delegate_to service
        end
      end
    end
  end

  # The places where attributes can be declared. The lambda takes the example and declares the block there.
  #
  # @example
  #   ContractHelper::PLACES.each do |place, declare|
  #     it "is an error in #{place}" do
  #       expect { declare.call(self, proc { string "title" }) }.to raise_error(Treaty::Exceptions::Definition)
  #     end
  #   end
  PLACES = {
    "a request" => ->(example, block) { example.build_contract(request: block) },
    "a response" => ->(example, block) { example.build_contract(response: block) },
    "an entity" => ->(example, block) { example.define_entity(&block) }
  }.freeze

  UNUSED_SIDE = proc { string :unused, :optional }
  private_constant :UNUSED_SIDE

  # @param request [Proc, Class] a block with attributes or an entity
  # @param response [Proc, Class] a block with attributes or an entity
  # @param name [String] the constant the contract is available under until the end of the example
  # @param returns [Hash] what the service returns when a controller calls the contract
  # @return [Contract]
  def build_contract(request: UNUSED_SIDE, response: UNUSED_SIDE, name: "TestTreaty", returns: {})
    Contract.new(define_treaty(name), request:, response:, returns:)
  end

  # Defines a contract with any versions, for examples that {#build_contract} does not fit.
  #
  # @param name [String] the constant the contract is available under until the end of the example
  # @yield runs in the class of the contract
  # @return [Class] a subclass of {Treaty::Action::Base}
  def define_treaty(name = "TestTreaty", &block)
    # The class gets its name before its body runs, so that errors of the declaration can show it.
    stub_const(name, Class.new(Treaty::Action::Base)).tap do |treaty|
      treaty.class_eval(&block) if block
    end
  end

  # Defines a contract with version 1 that delegates to this service, for examples about the service itself.
  #
  # @param executor [Array] the arguments of `delegate_to`
  # @param request [Proc] a block with attributes
  # @param response [Proc] a block with attributes
  # @param name [String] the constant the contract is available under until the end of the example
  # @return [Class] a subclass of {Treaty::Action::Base}
  def define_treaty_with_executor(*executor, request: UNUSED_SIDE, response: UNUSED_SIDE, name: "TestTreaty")
    define_treaty(name) do
      version 1 do
        request(&request)
        response(200, &response)
        delegate_to(*executor)
      end
    end
  end

  # Builds what a controller passes to `call!` as `inventory`.
  #
  # @param action [Symbol]
  # @yield the block of `treaty` in a controller, with `provide` in it
  # @return [Treaty::Action::Inventory::Collection]
  def build_inventory(action = :index, &block)
    Treaty::Action::Inventory::Factory.new(action).tap { |factory| factory.instance_eval(&block) }.collection
  end

  # @param name [String] the constant the entity is available under until the end of the example
  # @yield runs in the class of the entity
  # @return [Class] a subclass of {Treaty::Entity::Base}
  def define_entity(name = "TestEntity", &block)
    stub_const(name, Class.new(Treaty::Entity::Base)).tap { |entity| entity.class_eval(&block) }
  end

  # Builds an object for a service to return. Texts of errors call its class `Account`.
  #
  # @param superclass [Class]
  # @yield runs in the class of the object
  # @return [Object]
  def build_account(superclass = Object, &block)
    stub_const("Account", Class.new(superclass, &block)).new
  end

  # Autoloads constants from files, as Rails does, while the block runs.
  #
  # @param files [Hash{String => String}] a path, such as `notes/create_treaty.rb`, and the code of the file
  # @yield
  # @return [Object] what the block returns
  def with_autoloaded(files)
    directory = File.realpath(Dir.mktmpdir)
    loader = Zeitwerk::Loader.new.tap(&:enable_reloading)
    write_files(directory, files)
    loader.push_dir(directory)
    loader.setup

    yield
  ensure
    loader.unload
    loader.unregister
    FileUtils.remove_entry(directory)
  end

  # @param directory [String]
  # @param files [Hash{String => String}] a path in the directory and the code of the file
  # @return [void]
  def write_files(directory, files)
    files.each do |path, code|
      FileUtils.mkdir_p(File.dirname(File.join(directory, path)))
      File.write(File.join(directory, path), code)
    end
  end
end

RSpec.configure do |config|
  config.include ContractHelper
end
