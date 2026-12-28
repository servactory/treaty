# frozen_string_literal: true

module Languages
  module V1
    class ShowService < ApplicationService::Base
      input :params, type: Hash

      output :data, type: Hash

      private

      def call
        outputs.data = inputs.params
      end
    end
  end
end
