# frozen_string_literal: true

module Users
  class CreateTreaty < ApplicationTreaty
    version 1 do
      summary "User creation with format validation examples"

      request do
        object :user do
          string :email, format: :email

          string :username

          string :password,
                 format: {
                   is: :password,
                   message: "Password must be 8-16 characters with at least one digit, " \
                            "lowercase, and uppercase letter"
                 }

          string :recovery_email,
                 :optional,
                 format: { is: :email, message: "Recovery email must be valid" }

          string :birth_date, :optional, format: :date
          string :preferred_notification_time, :optional, format: :time

          string :email_verified, :optional, format: :boolean

          string :external_id, :optional, format: :uuid
        end
      end

      response 201 do
        object :user do
          string :id
          string :email, format: :email
          string :username
          string :recovery_email, :optional, format: :email
          string :birth_date, :optional, format: :date
          string :preferred_notification_time, :optional, format: :time
          string :email_verified, format: :boolean
          string :external_id, :optional, format: :uuid
          time :created_at
          time :updated_at
        end
      end

      delegate_to "Users::CreateService"
    end

    version 2 do
      summary "Extended user creation with Entity-based definition"

      request do
        use_entity Users::Create::RequestEntity
      end

      response 201 do
        use_entity Users::Create::ResponseEntity
      end

      delegate_to "Users::CreateService"
    end
  end
end
