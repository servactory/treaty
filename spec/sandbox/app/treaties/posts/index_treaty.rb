# frozen_string_literal: true

module Posts
  class IndexTreaty < ApplicationTreaty # rubocop:disable Metrics/ClassLength
    # The same as "1.0.0.rc1".
    version [1, 0, 0, :rc1] do
      deprecated true

      request do
        object :filters, :optional do
          string :title, :optional
          string :summary, :optional
          string :description, :optional
        end
      end

      response 200 do
        array :posts do
          string :title
          string :summary
        end

        object :meta, type: Hash
      end

      delegate_to ::Posts::V1::IndexService
    end

    version "1.0.0.rc2" do
      deprecated true

      request do
        object :filters, :optional do
          string :title, :optional
          string :summary, :optional
          string :description, :optional
        end
      end

      response 200 do
        array :posts do
          string :title
          string :summary
        end

        object :meta, type: Hash
      end

      delegate_to ::Posts::V1::IndexService
    end

    version 1 do
      # Ruby computes this condition once, when it loads the class. To check it on requests, write a block.
      deprecated(
        Gem::Version.new(ENV.fetch("RELEASE_VERSION", "0.0.0")) >=
          Gem::Version.new("17.0.0")
      )

      request do
        object :filters, :optional do
          string :title, :optional
          string :summary, :optional
          string :description, :optional
        end
      end

      response 200 do
        array :posts do
          string :title
          string :summary
        end

        object :meta, type: Hash
      end

      delegate_to(lambda do |params:|
        params
      end)
    end

    version 2 do
      request do
        object :filters, :optional do
          string :title, :optional
          string :summary, :optional
          string :description, :optional
        end
      end

      response 200 do
        array :posts do
          string :id
          string :title
          string :summary
          string :description
          string :content
        end

        object :meta do
          integer :count
          integer :page
          integer :limit
        end
      end

      delegate_to ::Posts::Stable::IndexService
    end

    version 3 do
      request do
        object :filters, :optional do
          string :title, :optional, transform: ->(value:) { value.strip.downcase }
          string :summary, :optional
          string :description, :optional
        end
      end

      response 200 do
        array :posts do
          string :id
          string :title
          string :summary
          string :description
          string :content
        end

        object :meta do
          integer :count
          integer :page
          integer :limit, default: 12
        end
      end

      delegate_to ::Posts::Stable::IndexService
    end

    version 4, default: true do
      request Posts::Index::RequestEntity

      response 200, Posts::Index::ResponseEntity

      delegate_to ::Posts::Stable::IndexService
    end

    version 5 do
      summary "Demonstrates type casting functionality"
      request do
        object :filters, :optional do
          string :title, :optional, transform: ->(value:) { value.strip.downcase }
          string :summary, :optional
          string :description, :optional
          string :published, :optional, cast: :boolean
          string :created_after, :optional, cast: :datetime
        end
      end

      response 200 do
        array :posts do
          string :id
          string :title
          string :summary
          string :description
          string :content
          time :created_at, cast: :integer
        end

        object :meta do
          integer :count
          integer :page
          integer :limit, default: 12
        end
      end

      delegate_to ::Posts::Stable::IndexService
    end

    version 6 do
      summary "Demonstrates date, time, and datetime types with casting"
      request do
        object :filters, :optional do
          string :title, :optional, transform: ->(value:) { value.strip.downcase }
          string :summary, :optional
          string :description, :optional
          string :published_on, :optional, cast: :date
          string :created_at, :optional, cast: :time
          string :updated_after, :optional, cast: :datetime
        end
      end

      response 200 do
        array :posts do
          string :id
          string :title
          string :summary
          string :description
          string :content
          date :published_on, cast: :string
          time :created_at, cast: :integer
          time :updated_at, cast: :string
        end

        object :meta do
          integer :count
          integer :page
          integer :limit, default: 12
        end
      end

      delegate_to ::Posts::Stable::IndexService
    end
  end
end
