# frozen_string_literal: true

module Treaty
  module Action
    module Response
      # The `response` of one version: its status and `self` in its block. Blocks and entities add their attributes to
      # the same level, and the entities do not change.
      #
      # @api private
      class Factory
        include Treaty::Entity::Attribute::DSL::Types

        CODES = 100..599
        private_constant :CODES

        # @return [Integer, Symbol] the status as it is written in the contract
        attr_reader :status

        # @return [Integer] the status as a number: `201` and `:created` are the same one
        attr_reader :code

        # @return [Treaty::Entity::Attribute::Collection]
        attr_reader :collection_of_attributes

        # @param status [Integer, Symbol]
        # @raise [Exceptions::Definition] if there is no such status
        def initialize(status)
          @status = status
          @code = code_of(status) || reject_status!
          @collection_of_attributes = Treaty::Entity::Attribute::Collection.new
        end

        # Closes the side: nothing can be added to it, and it is ready for requests.
        #
        # @return [self]
        def freeze
          collection_of_attributes.freeze

          super
        end

        private

        # The class decides whether an attribute is required by default.
        def attribute_class
          Attribute::Attribute
        end

        # The method, not the table of Rack: names that Rack has renamed, such as `:unprocessable_entity`, are missing
        # in the table, but still work.
        def code_of(status)
          case status
          when Integer then status if CODES.cover?(status)
          when Symbol then Rack::Utils.status_code(status)
          end
        rescue ArgumentError
          nil
        end

        # Raises {Exceptions::Definition}. The text names the class and the value: `got String: "201"`.
        def reject_status!
          raise Treaty::Exceptions::Definition,
                I18n.t(
                  "treaty.response.factory.invalid_status",
                  type: @status.class.to_s,
                  # `inspect` of a model asks the database for its columns.
                  value: @status.is_a?(Module) ? @status.to_s : @status.inspect
                )
        end

        # Has a text of its own: an entity can stand right after `response 200`, without `use_entity`.
        def reject_entity_class!(**details)
          raise Treaty::Exceptions::Definition, I18n.t("treaty.response.factory.invalid_entity_class", **details)
        end
      end
    end
  end
end
