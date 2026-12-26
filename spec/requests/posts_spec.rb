# frozen_string_literal: true

RSpec.describe "Posts" do
  include_context "with frozen time"

  let(:now_in_seconds) { 1_736_937_000 }

  describe "GET /posts" do
    let(:filters) { { title: "Title", summary: "Summary", description: "Description" } }
    let(:listed_post) do
      { id: a_uuid, title: "Title 1", summary: "Summary 1", description: "Description 1", content: "..." }
    end

    def list_posts(version, filters)
      get "/posts", params: { filters: }, headers: version_header(version)
    end

    def expect_posts(posts)
      expect(response).to have_http_status(:ok) & have_json_body(posts:, meta: { count: 1, page: 1, limit: 10 })
    end

    it "answers with version 1, whose service does not accept inventory" do
      list_posts("1", filters)

      expect(response).to have_http_status(:ok) & have_json_body(posts: nil, meta: nil)
    end

    it "answers with version 2" do
      list_posts("2", filters)

      expect_posts([listed_post])
    end

    it "answers with version 4" do
      list_posts("4", filters)

      expect_posts([{ **listed_post, created_at: "2025-01-15T10:30:00Z" }])
    end

    it "answers with version 5" do
      list_posts("5", { **filters, published: "true" })

      expect_posts([{ **listed_post, created_at: now_in_seconds }])
    end

    it "answers with version 6" do
      list_posts("6", { **filters, published_on: "2025-01-14", created_at: "2025-01-14T08:00:00Z" })

      expect_posts([{ **listed_post, published_on: nil, created_at: now_in_seconds, updated_at: nil }])
    end

    { "5" => :created_after, "6" => :updated_after }.each do |version, filter|
      it "accepts the filter #{filter} in version #{version}" do
        list_posts(version, { **filters, filter => "2025-01-14T08:00:00Z" })

        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe "POST /posts" do
    let(:text) { { title: "Hello World", summary: "Summary", content: "Two words" } }
    let(:socials) { [{ provider: "twitter", handle: "johndoe" }] }
    let(:author) { { name: "John Doe", bio: "Developer", socials: } }
    let(:statistics) { { featured: nil, rating: 0, views: 0 } }

    def create_post(version, **attributes)
      post "/posts", params: { signature: "...", post: attributes }, as: :json, headers: version_header(version)
    end

    def expect_post(**attributes)
      expect(response).to have_http_status(:created) & have_json_body(post: { id: a_uuid, **attributes })
    end

    it "answers with version 4, published_at left out" do
      sent = { **text, description: "Description", published: true, author: }

      create_post("4", **sent, title: " Hello World ", tags: %w[Ruby RAILS])

      expect_post(
        **sent,
        **statistics,
        published_at: "2025-01-15T10:30:00Z",
        tags: %w[ruby rails],
        created_at: now_in_seconds,
        updated_at: "2025-01-15T10:30:00Z"
      )
    end

    it "answers with version 5" do
      sent = { **text, description: "Description", published: true, author: }

      create_post(
        "5",
        **sent,
        title: " Hello World ",
        tags: %w[Ruby RAILS],
        published_on: "2025-01-14",
        scheduled_at: "2025-01-16T08:00:00Z"
      )

      expect_post(
        **sent,
        **statistics,
        tags: %w[ruby rails],
        published_on: nil,
        scheduled_at: nil,
        created_at: "2025-01-15T10:30:00Z",
        updated_at: now_in_seconds
      )
    end

    describe "with version 6" do
      let(:sent) { { **text, description: "Description", author: } }
      let(:answered) do
        { **sent, featured: nil, created_at: "2025-01-15T10:30:00Z", updated_at: now_in_seconds }
      end

      it "answers with the time, the tags and the statistics of a published post" do
        create_post("6", **sent, status: "published", published_at: "2025-01-14T08:00:00Z", tags: %w[Ruby RAILS])

        expect_post(
          **answered,
          status: "published",
          published_at: "2025-01-14T08:00:00+00:00",
          tags: %w[ruby rails],
          rating: 0,
          views: 0
        )
      end

      it "answers with the notes of a draft" do
        create_post("6", **sent, status: "draft", draft_notes: "Check it", tags: %w[Ruby RAILS])

        expect_post(**answered, status: "draft", draft_notes: "Check it")
      end
    end

    describe "with version 7" do
      let(:sent) { { **text, description: "Description", author: } }
      let(:answered) do
        { **sent, featured: nil, created_at: "2025-01-15T10:30:00Z", updated_at: now_in_seconds }
      end

      it "answers with the tags and the statistics of a public post" do
        create_post("7", **sent, visibility: "public", meta_description: "Greeting", tags: %w[Ruby RAILS])

        expect_post(
          **answered,
          visibility: "public",
          tags: %w[ruby rails],
          meta_description: nil,
          rating: 0,
          views: 0
        )
      end

      it "answers without the tags and the statistics of a private post" do
        create_post("7", **sent, visibility: "private", password: "Secret123", tags: %w[Ruby RAILS])

        expect_post(**answered, visibility: "private", password: nil)
      end
    end

    it "answers with version 8" do
      sent = { **text, description: "Description", published: true }
      author = { first_name: "John", last_name: "Doe", bio: "Developer", socials: }

      create_post("8", **sent, title: " Hello World ", tags: %w[Ruby RAILS], author:)

      expect_post(
        **sent,
        **statistics,
        tags: %w[ruby rails],
        slug: "hello-world",
        word_count: 2,
        author: { **author, full_name: "John Doe" },
        created_at: "2025-01-15T10:30:00Z",
        updated_at: "2025-01-15T10:30:00Z"
      )
    end

    it "answers with version 9" do
      create_post("9", **text, title: " Hello World ", tags: %w[Ruby RAILS], author:)

      expect_post(
        **text,
        tags: %w[Ruby RAILS],
        author:,
        created_at: "2025-01-15T10:30:00Z",
        updated_at: "2025-01-15T10:30:00Z"
      )
    end
  end
end
