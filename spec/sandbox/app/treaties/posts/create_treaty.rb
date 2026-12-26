# frozen_string_literal: true

module Posts
  class CreateTreaty < ApplicationTreaty # rubocop:disable Metrics/ClassLength
    version 1 do
      summary "The first version of the contract for creating a post"

      deprecated do
        Gem::Version.new(ENV.fetch("RELEASE_VERSION", "0.0.0")) >=
          Gem::Version.new("17.0.0")
      end

      request       { object :post, type: Hash }
      response(201) { object :post, type: Hash }

      delegate_to ::Posts::V1::CreateService
    end

    version 2 do
      summary "Added middle name to expand post data"

      deprecated(lambda do
        Gem::Version.new(ENV.fetch("RELEASE_VERSION", "0.0.0")) >=
          Gem::Version.new("18.0.0")
      end)

      request do
        object :post, :optional do
          string :title
          string :summary
          string :description, :optional
          string :content
        end
      end

      response 201 do
        object :post do
          string :id
          string :title
          string :summary
          string :description
          string :content
        end
      end

      delegate_to "Posts::Stable::CreateService"
    end

    version 3 do
      summary "Added author and socials to expand post data"

      # Several `request` blocks add up. Here and in the versions below, the first one is meant for the query string
      # and the second one for the body. Treaty does not tell them apart: it checks all `params` together.
      request do
        object :_self do
          string :signature
        end
      end

      request do
        object :post do
          string :title, transform: ->(value:) { value.strip }
          string :summary
          string :description, :optional
          string :content
          boolean :published, :optional

          array :tags, :optional do
            string :_self, transform: ->(value:) { value.downcase }
          end

          object :author do
            string :name
            string :bio

            array :socials, :optional do
              string :provider, in: %w[twitter linkedin github]
              string :handle, as: :value
            end
          end
        end
      end

      response 201 do
        object :post do
          string :id
          string :title
          string :summary
          string :description
          string :content
          boolean :published
          boolean :featured

          array :tags do
            string :_self
          end

          object :author do
            string :name
            string :bio

            array :socials do
              string :provider
              string :value, as: :handle
            end
          end

          integer :rating
          integer :views

          time :created_at
          time :updated_at
        end
      end

      delegate_to "posts/stable/create_service"
    end

    version 4 do
      summary "Demonstrates type casting functionality"

      request do
        object :_self do
          string :signature
        end
      end

      request do
        object :post do
          string :title, transform: ->(value:) { value.strip }
          string :summary
          string :description, :optional
          string :content
          boolean :published, :optional

          string :published_at, :optional, cast: :datetime

          array :tags, :optional do
            string :_self, transform: ->(value:) { value.downcase }
          end

          object :author do
            string :name
            string :bio

            array :socials, :optional do
              string :provider, in: %w[twitter linkedin github]
              string :handle, as: :value
            end
          end
        end
      end

      response 201 do
        object :post do
          string :id
          string :title
          string :summary
          string :description
          string :content
          boolean :published
          boolean :featured

          datetime :published_at, cast: :string

          array :tags do
            string :_self
          end

          object :author do
            string :name
            string :bio

            array :socials do
              string :provider
              string :value, as: :handle
            end
          end

          integer :rating
          integer :views

          time :created_at, cast: :integer
          time :updated_at, cast: :string
        end
      end

      delegate_to "posts/stable/create_service"
    end

    version 5 do
      summary "Demonstrates date, time, and datetime types with casting"

      request do
        object :_self do
          string :signature
        end
      end

      request do
        object :post do
          string :title, transform: ->(value:) { value.strip }
          string :summary
          string :description, :optional
          string :content
          boolean :published, :optional

          string :published_on, :optional, cast: :date

          string :scheduled_at, :optional, cast: :time

          array :tags, :optional do
            string :_self, transform: ->(value:) { value.downcase }
          end

          object :author do
            string :name
            string :bio

            array :socials, :optional do
              string :provider, in: %w[twitter linkedin github]
              string :handle, as: :value
            end
          end
        end
      end

      response 201 do
        object :post do
          string :id
          string :title
          string :summary
          string :description
          string :content
          boolean :published
          boolean :featured

          date :published_on, cast: :string

          time :scheduled_at, cast: :integer

          array :tags do
            string :_self
          end

          object :author do
            string :name
            string :bio

            array :socials do
              string :provider
              string :value, as: :handle
            end
          end

          integer :rating
          integer :views

          time :created_at, cast: :string
          time :updated_at, cast: :integer
        end
      end

      delegate_to "posts/stable/create_service"
    end

    version 6 do
      summary "Demonstrates conditional attributes with if option"

      request do
        object :_self do
          string :signature
        end
      end

      request do
        object :post do
          string :title, transform: ->(value:) { value.strip }
          string :summary
          string :description, :optional
          string :content
          string :status, :optional, in: %w[draft published archived], default: "draft"

          string :published_at,
                 :optional,
                 cast: :datetime,
                 if: ->(post:) { post[:status] == "published" }

          array :tags, :optional, if: ->(post:) { post[:status] != "draft" } do
            string :_self, transform: ->(value:) { value.downcase }
          end

          string :draft_notes, :optional, if: ->(post:) { post[:status] == "draft" }

          object :author do
            string :name
            string :bio

            array :socials, :optional do
              string :provider, in: %w[twitter linkedin github]
              string :handle, as: :value
            end
          end
        end
      end

      response 201 do
        object :post do
          string :id
          string :title
          string :summary
          string :description
          string :content
          string :status
          boolean :featured

          datetime :published_at, cast: :string, if: ->(post:) { post[:status] == "published" }

          array :tags, if: ->(post:) { post[:status] != "draft" } do
            string :_self
          end

          string :draft_notes, if: ->(post:) { post[:status] == "draft" }

          object :author do
            string :name
            string :bio

            array :socials do
              string :provider
              string :value, as: :handle
            end
          end

          integer :rating, if: ->(post:) { post[:status] == "published" }
          integer :views, if: ->(post:) { post[:status] == "published" }

          time :created_at, cast: :string
          time :updated_at, cast: :integer
        end
      end

      delegate_to "posts/stable/create_service"
    end

    version 7 do
      summary "Demonstrates conditional attributes with unless option"

      request do
        object :_self do
          string :signature
        end
      end

      request do
        object :post do
          string :title, transform: ->(value:) { value.strip }
          string :summary
          string :description, :optional
          string :content
          string :visibility, :optional, in: %w[public private internal], default: "public"

          string :password,
                 :optional,
                 unless: ->(post:) { post[:visibility] == "public" }

          array :tags, :optional, unless: ->(post:) { post[:visibility] == "private" } do
            string :_self, transform: ->(value:) { value.downcase }
          end

          string :meta_description, :optional, unless: (lambda do |post:|
            %w[private internal].include?(post[:visibility])
          end)

          object :author do
            string :name
            string :bio

            array :socials, :optional do
              string :provider, in: %w[twitter linkedin github]
              string :handle, as: :value
            end
          end
        end
      end

      response 201 do
        object :post do
          string :id
          string :title
          string :summary
          string :description
          string :content
          string :visibility
          boolean :featured

          array :tags, unless: ->(post:) { post[:visibility] == "private" } do
            string :_self
          end

          string :meta_description, unless: ->(post:) { %w[private internal].include?(post[:visibility]) }

          object :author do
            string :name
            string :bio

            array :socials do
              string :provider
              string :value, as: :handle
            end
          end

          integer :rating, unless: ->(post:) { post[:visibility] == "private" }
          integer :views, unless: ->(post:) { post[:visibility] == "private" }

          time :created_at, cast: :string
          time :updated_at, cast: :integer
        end
      end

      delegate_to "posts/stable/create_service"
    end

    version 8 do
      summary "Demonstrates computed attributes"

      request do
        object :_self do
          string :signature
        end
      end

      request do
        object :post do
          string :title, transform: ->(value:) { value.strip }
          string :summary
          string :description, :optional
          string :content
          boolean :published, :optional

          array :tags, :optional do
            string :_self, transform: ->(value:) { value.downcase }
          end

          object :author do
            string :first_name
            string :last_name
            string :bio

            string :full_name, :optional, computed: (lambda do |**attributes|
              "#{attributes.dig(:post, :author, :first_name)} #{attributes.dig(:post, :author, :last_name)}"
            end)

            array :socials, :optional do
              string :provider, in: %w[twitter linkedin github]
              string :handle, as: :value
            end
          end

          integer :word_count, :optional, computed: (lambda do |**attributes|
            attributes.dig(:post, :content).to_s.split.size
          end)

          string :slug, :optional, computed: (lambda do |**attributes|
            attributes.dig(:post, :title).to_s.downcase.gsub(/\s+/, "-").gsub(/[^a-z0-9-]/, "")
          end)
        end
      end

      response 201 do
        object :post do
          string :id
          string :title
          string :summary
          string :description
          string :content
          boolean :published
          boolean :featured

          array :tags do
            string :_self
          end

          object :author do
            string :first_name
            string :last_name
            string :full_name
            string :bio

            array :socials do
              string :provider
              string :value, as: :handle
            end
          end

          string :slug, computed: (lambda do |**attributes|
            attributes.dig(:post, :title).to_s.downcase.gsub(/\s+/, "-").gsub(/[^a-z0-9-]/, "")
          end)

          integer :word_count
          integer :rating
          integer :views

          time :created_at, cast: :string
          time :updated_at, cast: :string
        end
      end

      delegate_to "posts/stable/create_service"
    end

    version 9 do
      summary "Demonstrates use_entity for nested structures"

      request do
        object :_self do
          string :signature
        end
      end

      request do
        object :post do
          string :title, transform: ->(value:) { value.strip }
          string :summary
          string :content

          array :tags, :optional do
            string :_self
          end

          object :author do
            use_entity(Shared::AuthorEntity)
          end
        end
      end

      response 201 do
        object :post do
          string :id
          string :title
          string :summary
          string :content

          array :tags do
            string :_self
          end

          object :author do
            use_entity(Shared::AuthorEntity)
          end

          time :created_at, cast: :string
          time :updated_at, cast: :string
        end
      end

      delegate_to "posts/stable/create_service"
    end
  end
end
