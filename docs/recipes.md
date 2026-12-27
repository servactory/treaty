# Recipes

[← Back to Documentation](./README.md)

Complete solutions for common tasks. They use `ApplicationTreaty` from the [Quick Start](../README.md#-quick-start) and the [error handler](./errors.md#answer-the-client), and read the version from the header [`X-Api-Version`](./versioning.md#where-the-version-comes-from).

## A List with Pages, Filters and Sorting

Values in a query string are strings, so the attributes are strings too, and `cast:` converts them:

```ruby
# app/treaties/posts/index_treaty.rb
class Posts::IndexTreaty < ApplicationTreaty
  version 1, default: true do
    request do
      string :status, :optional, in: { in: ["", "draft", "published"], message: "status must be draft or published" }
      string :since, :optional, cast: :datetime

      string :sort, in: %w[created_at title], default: "created_at"
      string :direction, in: %w[asc desc], default: "desc"

      string :page, :optional, cast: :integer, default: 1
      string :limit, :optional, cast: :integer, in: %w[12 24 48], default: 12
    end

    response 200 do
      array :posts do
        integer :id
        string :title
        string :status
        time :created_at
      end

      object :meta do
        integer :page
        integer :limit
        integer :total
        integer :total_pages
      end
    end

    delegate_to Posts::IndexService
  end
end
```

```ruby
# app/services/posts/index_service.rb
class Posts::IndexService
  def self.call(params:)
    posts = Post.all
    posts = posts.where(status: params[:status]) if params[:status].present?
    posts = posts.where(created_at: params[:since]..) if params[:since]

    limit = params[:limit]
    total = posts.count
    total_pages = total.fdiv(limit).ceil
    page = params[:page].clamp(1, [total_pages, 1].max)

    {
      posts: posts.order(params[:sort] => params[:direction], id: params[:direction]).limit(limit).offset((page - 1) * limit),
      meta: { page: page, limit: limit, total: total, total_pages: total_pages }
    }
  end
end
```

```ruby
# app/controllers/posts_controller.rb
class PostsController < ApplicationController
  treaty :index
end

# 13 published posts, GET /posts?status=published&sort=title&direction=asc&page=2
# => 200:
# {
#   "posts": [
#     { "id": 13, "title": "Post 13", "status": "published", "created_at": "2026-01-15T10:30:00.000Z" }
#   ],
#   "meta": { "page": 2, "limit": 12, "total": 13, "total_pages": 2 }
# }
#
# GET /posts?status=archived => 422: status must be draft or published
# GET /posts?sort=password => 422: Attribute 'sort' must be one of: created_at, title. Got: 'password'
# GET /posts?limit=100 => 422: Attribute 'limit' must be one of: 12, 24, 48. Got: '100'
# GET /posts?page=two => 422: Cast failed for attribute 'page' from 'string' to 'integer'
```

- A form sends empty fields. `status`, `since`, `page` and `limit` can be empty, `sort` and `direction` cannot
- `status` has no `cast:`, so an empty string stays as it is and has to be in the list of `in:`
- `in:` protects `order`: no other column gets there
- `clamp` turns `?page=0` into the first page and `?page=99` into the last one
- The second key in `order` keeps posts with the same title in a fixed order, so none appears on two pages

For filters in one object, `GET /posts?filter[status]=draft`, put `status` and `since` in `object :filter, default: {}`. Without filters the service then gets `filter: {}`.

## Create a Record with Nested Data

The author is found by email or created. Tags are shared between posts:

```ruby
# app/treaties/posts/create_treaty.rb
class Posts::CreateTreaty < ApplicationTreaty
  version 1, default: true do
    request do
      object :post do
        string :title
        string :content
        string :status, in: %w[draft published], default: "draft"

        object :author do
          string :name
          string :email, format: :email, transform: ->(value:) { value.downcase }
        end

        array :tags, :optional, default: [], transform: ->(value:) { value.uniq } do
          string :_self, transform: ->(value:) { value.strip.downcase }
        end
      end
    end

    response 201 do
      object :post do
        integer :id
        string :title
        string :content
        string :status

        object :author do
          integer :id
          string :name
        end

        array :tags, computed: ->(post:) { post.tags.map(&:name) } do
          string :_self
        end

        time :created_at
      end
    end

    delegate_to Posts::CreateService
  end
end
```

```ruby
# app/services/posts/create_service.rb
class Posts::CreateService
  def self.call(params:)
    params[:post] => { author:, tags:, **attributes }

    post = Post.transaction do
      Post.create!(
        **attributes,
        author: Author.create_with(name: author[:name]).find_or_create_by!(email: author[:email]),
        tags: tags.map { |name| Tag.find_or_create_by!(name: name) }
      )
    end

    { post: post }
  end
end
```

```ruby
# app/models/post.rb
class Post < ApplicationRecord
  belongs_to :author
  has_and_belongs_to_many :tags
end
```

```ruby
# app/controllers/posts_controller.rb
class PostsController < ApplicationController
  treaty :create
end

# POST /posts
# {
#   "post": {
#     "title": "Hello",
#     "content": "First post",
#     "author": { "name": "Ann", "email": "Ann@example.com" },
#     "tags": ["Ruby", "rails", "ruby "]
#   }
# }
# => 201:
# {
#   "post": {
#     "id": 1,
#     "title": "Hello",
#     "content": "First post",
#     "status": "draft",
#     "author": { "id": 1, "name": "Ann" },
#     "tags": ["ruby", "rails"],
#     "created_at": "2026-01-15T10:30:00.000Z"
#   }
# }
#
# No email => 422: Attribute 'post.author.email' is required but was not provided or is empty
# "tags": ["ruby", 5] => 422: Attribute 'post.tags[1]' must be a String, got Integer
# No tags => 201: "tags": []
```

The service returns the record, and Treaty reads the declared attributes from it. `computed:` turns the records of tags into names.

If several contracts accept an author, move its attributes to an [entity](./attributes.md#entities).

## Tell the Service the Version

If the versions differ only in names or in the shape of the data, [options](./versioning.md#adapt-an-old-version-with-options) are enough. If they do different things, a lambda tells the service the version.

Here a user of version 1 is active at once, and a user of version 2 has to confirm the email:

```ruby
# app/treaties/users/create_treaty.rb
class Users::CreateTreaty < ApplicationTreaty
  version 1, default: true do
    request do
      string :name
      string :email, format: :email
    end

    response 201 do
      integer :id
      string :name
    end

    delegate_to ->(params:) { Users::CreateService.call(params: params, version: 1) }
  end

  version 2 do
    request do
      string :name
      string :email, format: :email
    end

    response 201 do
      integer :id
      string :name
      string :status
    end

    delegate_to ->(params:) { Users::CreateService.call(params: params, version: 2) }
  end
end
```

```ruby
# app/services/users/create_service.rb
class Users::CreateService
  def self.call(params:, version:)
    status = version == 1 ? "active" : "unconfirmed"

    User.create!(**params, status: status)
  end
end
```

```ruby
# app/controllers/users_controller.rb
class UsersController < ApplicationController
  treaty :create
end

# POST /users, { "name": "Ann", "email": "ann@example.com" }
# X-Api-Version: 1 => 201: { "id": 1, "name": "Ann" }
# X-Api-Version: 2 => 201: { "id": 2, "name": "Ann", "status": "unconfirmed" }
```

If the service needs data from the controller, write `->(params:, inventory:) { … }`.

If the versions have little in common, give each its own service, such as `Users::V1::CreateService`. You can then delete version 1 together with its service.

## A Servactory Service with Data from the Controller

A signed-in user comments on a post. The service gets the user from the controller and refuses if comments are closed:

```ruby
# app/treaties/comments/create_treaty.rb
class Comments::CreateTreaty < ApplicationTreaty
  version 1, default: true do
    request do
      string :post_id, cast: :integer

      object :comment do
        string :text
      end
    end

    response 201 do
      object :comment do
        integer :id
        string :text

        object :user do
          string :name
        end
      end
    end

    delegate_to Comments::CreateService
  end
end
```

```ruby
# app/services/comments/create_service.rb
class Comments::CreateService < Servactory::Base
  input :params, type: Hash
  input :inventory, type: Treaty::Action::Executor::Inventory

  internal :post, type: Post

  output :data, type: Hash

  make :find_post
  make :check_post
  make :create_comment

  private

  def find_post
    internals.post = Post.find(inputs.params[:post_id])
  end

  def check_post
    fail!(:closed, message: "Comments are closed") if internals.post.closed?
  end

  def create_comment
    comment = internals.post.comments.create!(user: inputs.inventory.current_user, **inputs.params[:comment])

    outputs.data = { comment: comment }
  end
end
```

`current_user` is a method of your `ApplicationController`:

```ruby
# app/controllers/comments_controller.rb
class CommentsController < ApplicationController
  treaty :create do
    provide :current_user
  end
end
```

```ruby
# config/routes.rb
Rails.application.routes.draw do
  resources :posts, only: [] do
    resources :comments, only: :create
  end
end

# POST /posts/1/comments, { "comment": { "text": "Thank you" } }
# => 201: { "comment": { "id": 1, "text": "Thank you", "user": { "name": "Ann" } } }
#
# Comments are closed => 422: Comments are closed
# No such post => 404: Request rejected: Not Found
```

If an action without `provide` uses the service too, add `required: false` to `input :inventory`. If all attributes of a request are optional, see [Servactory](./contracts.md#servactory).

## Test a Contract That Needs Data from the Controller

The test builds the data that `provide` gives in the controller. It checks the contract and the service from the previous recipe:

```ruby
# spec/treaties/comments/create_treaty_spec.rb
require "rails_helper"

RSpec.describe Comments::CreateTreaty do
  subject(:result) { described_class.call!(version: "1", params: params, inventory: provided.collection) }

  let(:provided) { Treaty::Action::Inventory::Factory.new(:create) }
  let(:params) { { post_id: post.id.to_s, comment: { text: "Thank you" } } }
  let(:post) { Post.create!(title: "Hello") }
  let(:user) { User.create!(name: "Ann") }

  before { provided.provide :current_user, from: user }

  it "creates a comment of the current user" do
    expect(result.status).to eq(201)
    expect(result.data).to match(comment: { id: Integer, text: "Thank you", user: { name: "Ann" } })
    expect(post.comments.sole.user).to eq(user)
  end

  it "rejects a comment without a text" do
    params[:comment] = { text: "" }

    expect { result }.to raise_error(
      Treaty::Exceptions::Validation,
      "Attribute 'comment.text' is required but was not provided or is empty"
    )
  end

  it "refuses if comments are closed" do
    post.update!(closed: true)

    expect { result }.to raise_error(Treaty::Exceptions::Failure, "Comments are closed")
  end
end

# 3 examples, 0 failures
```

Write the keys of nested hashes [as symbols](./contracts.md#calling-a-contract-yourself). `post_id` is a string, as it comes from the route.

This test does not run the controller. A request spec checks what it provides and which status the client gets.

Replace `sign_in` with the way your application signs users in:

```ruby
# spec/requests/comments_spec.rb
require "rails_helper"

RSpec.describe "Comments", type: :request do
  it "responds with 404 if there is no such post" do
    sign_in User.create!(name: "Ann")

    post "/posts/0/comments", params: { comment: { text: "Thank you" } }, headers: { "X-Api-Version" => "1" }, as: :json

    expect(response).to have_http_status(:not_found)
    expect(response.parsed_body).to eq("error" => { "message" => "Request rejected: Not Found" })
  end
end
```

## See Also

- [Contracts](./contracts.md) - Requests, responses, services and controllers
- [Attributes](./attributes.md) - Types, nested data and entities
- [Options](./options.md) - Checks and transformations of values
- [Versioning](./versioning.md) - Choosing, adding and removing versions
- [Errors](./errors.md) - Exceptions, statuses and translations

[← Back to Documentation](./README.md)
