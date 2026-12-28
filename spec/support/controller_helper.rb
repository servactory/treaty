# frozen_string_literal: true

# Declares controllers and routes inside examples, so that a request goes through the middleware of the sandbox
# without a change of its own routes.
#
# @example
#   let(:app) { build_app { post "notes", to: "notes#create" } }
#
#   define_controller("NotesController") { treaty :create }
#
#   post "/notes", params: { title: "Hello" }, as: :json, headers: version_header("1")
module ControllerHelper
  # @param name [String] the constant the controller is available under until the end of the example
  # @param parent [Class]
  # @yield runs in the class of the controller
  # @return [Class]
  def define_controller(name, parent: ApplicationController, &block)
    stub_const(name, Class.new(parent)).tap { |controller| controller.class_eval(&block) if block }
  end

  # @yield the block of `Rails.application.routes.draw`
  # @return [Proc] a Rack application with only these routes and the settings of the sandbox
  def build_app(&block)
    routes = ActionDispatch::Routing::RouteSet.new
    routes.draw(&block)
    application = own_middleware.build(routes)

    ->(env) { application.call(env.merge(Rails.application.env_config)) }
  end

  # @param version [String]
  # @return [Hash] the header that `config.version` of the sandbox reads
  def version_header(version)
    { "Accept" => "application/vnd.myapp-v#{version}+json" }
  end

  private

  # Leaves out middleware that is an object rather than a class, such as the local cache: it keeps one next
  # application, so a second stack would take it away from the sandbox, whose own routes would then answer 404.
  def own_middleware
    Rails.application.config.middleware.dup.tap do |stack|
      stack.middlewares = stack.middlewares.select { |middleware| middleware.klass.is_a?(Class) }
    end
  end
end

RSpec.configure do |config|
  config.include ControllerHelper, type: :request
end
