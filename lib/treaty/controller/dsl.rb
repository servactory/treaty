# frozen_string_literal: true

module Treaty
  module Controller
    # Adds `treaty` to the controllers of the application. {Engine} includes it into `ActionController::Base` and
    # `ActionController::API`.
    module DSL
      # @param base [Class]
      # @return [void]
      def self.included(base)
        base.extend(ClassMethods)
        base.include(InstanceMethods)
      end

      # What is available in the class of a controller.
      module ClassMethods
        private

        # Defines the action `action_name`. It checks the request against a contract, calls the service
        # of the contract and renders what the service returned as JSON, with the status from `response`.
        # A rejected request raises {Exceptions::Rejection}, handle it with `rescue_from`.
        #
        # The contract is found by name: `treaty :create` in `PostsController` uses `Posts::CreateTreaty`.
        # If `Admin::PostsController` inherits the action, it uses `Admin::Posts::CreateTreaty`, and if there is
        # none, `Posts::CreateTreaty`. If it calls `treaty :create` itself, only `Admin::Posts::CreateTreaty` will do.
        # Pass `treaty_class` to use a class with another name, in the controllers that inherit the action too.
        #
        # The block lists the data that the service receives as `inventory:`, see {Action::Inventory::Factory}.
        # `self` in the block is not the controller: refer to a controller method by a symbol or call it
        # in a lambda. The block runs on every request.
        #
        # @param action_name [Symbol]
        # @param treaty_class [Class, nil] a subclass of {Action::Base}
        # @return [void]
        # @raise [Exceptions::Definition] if `treaty_class` is not a contract
        #
        # @example
        #   class PostsController < ApplicationController
        #     treaty :index do
        #       provide :current_user
        #       provide :posts, from: :published_posts
        #       provide :host, from: -> { request.host }
        #     end
        #
        #     treaty :create, Contracts::NewPost
        #
        #     private
        #
        #     def published_posts
        #       Post.published
        #     end
        #   end
        #
        #   class Posts::IndexService
        #     def self.call(params:, inventory:)
        #       { posts: inventory.posts }
        #     end
        #   end
        #
        # @!visibility public
        def treaty(action_name, treaty_class = nil, &block) # rubocop:disable Metrics/MethodLength
          validate_treaty_class!(action_name, treaty_class) unless treaty_class.nil?

          controller = self

          define_method(action_name) do
            @treaty_controller = controller
            inventory_collection = treaty_build_inventory_for(action_name, block)

            treaty_result = (treaty_class || self.treaty_class).call!(
              context: self,
              inventory: inventory_collection,
              version: treaty_version,
              params:
            )

            render json: treaty_result.data, status: treaty_result.status
          end
        end

        # Rejects anything but a contract while the controller is being loaded, not on the first request.
        def validate_treaty_class!(action_name, treaty_class)
          return if treaty_class.is_a?(Class) && treaty_class < Treaty::Action::Base

          raise Treaty::Exceptions::Definition,
                I18n.t(
                  "treaty.controller.invalid_treaty_class",
                  action: action_name.to_s,
                  type: treaty_class.class.to_s,
                  value: treaty_class.to_s
                )
        end
      end

      # What an action uses to find its contract and version. A controller can override these methods.
      module InstanceMethods
        # The contract of the current action, unless `treaty` names it.
        #
        # The class is looked up by the name of this controller, then by the names of its parents up to the one with
        # `treaty`. A controller without a name is skipped. If {#treaty_class_name} is overridden, only the name it
        # returns is looked up. Before the action has started, as in `before_action`, the parents are not known yet.
        #
        # @return [Class] a subclass of {Action::Base}
        # @raise [Exceptions::Definition] if there is no such class. A mistake in the file of the class is raised as
        #   it is.
        def treaty_class
          class_name = treaty_class_name
          class_names = treaty_class_names
          class_names = [class_name] unless class_names.first == class_name

          class_names.each do |name|
            treaty_class = Treaty::Constant.find(name)
            return treaty_class if treaty_class
          end

          raise Treaty::Exceptions::Definition,
                I18n.t("treaty.controller.treaty_class_not_found", class_name: class_names.join(", "))
        end

        # @return [String] such as `Posts::CreateTreaty` for `create` in `PostsController`. The class may not exist.
        def treaty_class_name
          treaty_class_names.first
        end

        # @return [Object, nil] what `config.version` has read from the request, see {Configuration#version}
        # @raise [Exceptions::Rejection] if `config.version` refuses, or if it fails with an exception that has
        #   a status in Rails
        # @raise [Exceptions::Execution] if `config.version` fails otherwise
        def treaty_version
          version = Treaty::Engine.config.treaty.version
          return if version.nil?

          text = ->(exception:, **) { I18n.t("treaty.configuration.version_error", exception:) }

          Treaty::Boundary.call(text) { version.call(self) }
        end

        private

        # The names for this controller and its parents up to the one with `treaty`, the nearest first.
        def treaty_class_names
          declared_in = @treaty_controller || self.class
          controllers = self.class.ancestors.select { |ancestor| ancestor <= declared_in }
          controller_names = controllers.filter_map(&:name).presence || [self.class.to_s]

          controller_names.map do |controller_name|
            "#{controller_name.delete_suffix('Controller')}::#{action_name.to_s.camelize}Treaty"
          end
        end

        # `nil` if `treaty` has no block, and then the service gets no `inventory:`.
        def treaty_build_inventory_for(action_name, block)
          return nil unless block

          factory = Treaty::Action::Inventory::Factory.new(action_name)
          factory.instance_eval(&block)
          factory.collection
        end
      end
    end
  end
end
