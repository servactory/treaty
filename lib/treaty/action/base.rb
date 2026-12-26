# frozen_string_literal: true

module Treaty
  module Action
    # Superclass of contracts. A contract says what an action of an API accepts, what it answers and which service does
    # the work. It has one or several versions, and every request goes to one of them.
    #
    # {Versions::DSL::ClassMethods#version} declares a version, {Controller::DSL::ClassMethods#treaty} connects
    # the contract to an action, and {Context::Callable#call!} calls it without a controller.
    #
    # A subclass of a contract does not get its versions.
    #
    # @example
    #   class ApplicationTreaty < Treaty::Action::Base
    #   end
    #
    #   # app/treaties/posts/create_treaty.rb
    #   class Posts::CreateTreaty < ApplicationTreaty
    #     version 1, default: true do
    #       summary "Create a post"
    #
    #       request do
    #         object :post do
    #           string :title
    #         end
    #       end
    #
    #       response 201 do
    #         object :post do
    #           string :id
    #           string :title
    #         end
    #       end
    #
    #       delegate_to Posts::CreateService
    #     end
    #   end
    #
    #   class Posts::CreateService
    #     def self.call(params:)
    #       { post: { id: "1", **params[:post] } }
    #     end
    #   end
    #
    #   class PostsController < ApplicationController
    #     treaty :create
    #   end
    #
    #   # POST /posts with the body { "post": { "title": "Hello" } }
    #   # => 201 { "post": { "id": "1", "title": "Hello" } }
    class Base
      include Info::DSL
      include Context::DSL
      include Versions::DSL
    end
  end
end
