# frozen_string_literal: true

module Users
  module Create
    class ResponseEntity < ApplicationEntity
      object :user do
        string :id

        string :email, format: :email

        string :username,
               required: { is: true, message: "Username is required" }

        string :recovery_email,
               :optional,
               format: { is: :email, message: "Recovery email must be a valid email address" }

        string :role, :optional, in: %w[admin user guest], default: { is: "user" }

        string :last_login_at, :optional, format: :datetime

        string :birth_date, :optional, format: :date

        string :preferred_notification_time, :optional, format: :time

        string :email_verified, :optional, format: :boolean, default: { is: "false" }

        string :session_duration, :optional, format: :duration

        string :external_id, :optional, format: :uuid

        time :created_at, cast: :string
        time :updated_at, cast: :string
      end
    end
  end
end
