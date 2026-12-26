# frozen_string_literal: true

module Users
  class CreateService < ApplicationService::Base
    input :params, type: Hash, required: false, default: {}

    output :data, type: Hash

    private

    def call # rubocop:disable Metrics/AbcSize
      user_params = inputs.params[:user] || {}

      user_params[:id] ||= SecureRandom.uuid

      user_params[:created_at] ||= Time.current
      user_params[:updated_at] ||= Time.current

      user_params[:role] ||= "user"

      user_params[:email_verified] ||= "false"

      outputs.data = { user: user_params }
    end
  end
end
