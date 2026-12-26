# frozen_string_literal: true

module Users
  module Create
    class RequestEntity < ApplicationEntity
      object :user do
        string :email, format: :email

        string :username,
               required: { is: true, message: "Username is required" }

        string :recovery_email,
               :optional,
               format: { is: :email, message: "Recovery email must be a valid email address" }

        string :password,
               format: {
                 is: :password,
                 message: lambda do |attribute:, **|
                   "#{attribute.to_s.capitalize} must be 8-16 characters with at least one digit, " \
                     "lowercase, and uppercase letter"
                 end
               }

        string :role, :optional, in: %w[admin user guest], default: { is: "user" }

        string :last_login_at, :optional, format: :datetime

        string :birth_date, :optional, format: :date

        string :preferred_notification_time, :optional, format: :time

        string :email_verified, :optional, format: :boolean

        string :session_duration, :optional, format: :duration

        string :external_id, :optional, format: :uuid
      end
    end
  end
end
