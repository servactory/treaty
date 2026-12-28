# frozen_string_literal: true

RSpec.describe "Posts" do
  include_context "with frozen time"

  it "are listed by a query string, whose strings become dates and times" do
    filters = { title: "Title", summary: "Summary", published: "true", created_after: "2025-01-14T08:00:00Z" }

    get "/posts", params: { filters: }, headers: version_header("5")

    expect(response).to have_http_status(:ok) & have_json_body(
      posts: [
        {
          id: a_uuid, title: "Title 1", summary: "Summary 1", description: "Description 1", content: "...",
          created_at: 1_736_937_000
        }
      ],
      meta: { count: 1, page: 1, limit: 10 }
    )
  end

  it "are created from JSON" do
    author = { first_name: "John", last_name: "Doe", bio: "...", socials: [{ provider: "twitter", handle: "jd" }] }
    sent = { summary: "Summary", description: "Description", content: "Two words", published: true }
    params = { signature: "...", post: { **sent, title: " Hello World ", tags: %w[Ruby RAILS], author: } }

    post "/posts", params:, as: :json, headers: version_header("8")

    expect(response).to have_http_status(:created) & have_json_body(
      post: {
        **sent,
        id: a_uuid, title: "Hello World", tags: %w[ruby rails], slug: "hello-world", word_count: 2,
        author: { **author, full_name: "John Doe" }, featured: nil, rating: 0, views: 0,
        created_at: "2025-01-15T10:30:00Z", updated_at: "2025-01-15T10:30:00Z"
      }
    )
  end
end
