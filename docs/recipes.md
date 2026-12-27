# Recipes

Complete solutions for common tasks: a contract, a service, a request and an answer. The recipes assume `ApplicationTreaty` and the handler of errors from the [Quick Start](../README.md#-quick-start), and `config.version` that reads the header `X-Api-Version`, as in [Versioning](./versioning.md#where-the-version-comes-from).

- [A list with pages, filters and sorting](#a-list-with-pages-filters-and-sorting)
- [Create a record with nested data](#create-a-record-with-nested-data)
- [One service for two versions](#one-service-for-two-versions)
- [A service of Servactory with data from the controller](#a-service-of-servactory-with-data-from-the-controller)
- [Test a contract that needs data from the controller](#test-a-contract-that-needs-data-from-the-controller)

## A list with pages, filters and sorting

`GET /posts` with everything in the query string. All values arrive there as strings, so the attributes are strings, and `cast:` converts them.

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
```

`GET /posts?status=published&sort=title&direction=asc&page=2`, when there are 13 published posts:

```json
{
  "posts": [
    { "id": 13, "title": "Post 13", "status": "published", "created_at": "2026-01-15T10:30:00.000Z" }
  ],
  "meta": { "page": 2, "limit": 12, "total": 13, "total_pages": 2 }
}
```

| Request | Answer |
|---|---|
| `GET /posts` | The first page, the last posts first |
| `GET /posts?status=&since=&page=&limit=` | The same: a form sends empty fields, and these four may be empty |
| `GET /posts?sort=` | 422: `Attribute 'sort' is required but was not provided or is empty` |
| `GET /posts?status=archived` | 422: `status must be draft or published` |
| `GET /posts?sort=password` | 422: `Attribute 'sort' must be one of: created_at, title. Got: 'password'` |
| `GET /posts?limit=100` | 422: `Attribute 'limit' must be one of: 12, 24, 48. Got: '100'` |
| `GET /posts?page=two` | 422: `Cast failed for attribute 'page' from 'string' to 'integer'` |

- `status` has no `cast:`, so an empty string stays as it is. It is in the list of `in:` to be accepted, and the message is there because the usual one would show the empty string among the values
- `sort` and `direction` may be left out, but not sent empty. In a form give them a list where one of the values is always selected
- The names in `sort` go to `order` as they are. The list of `in:` makes sure that no other column gets there
- `clamp` keeps the number of the page between the first and the last one: `?page=0` gives the first page, `?page=99` the last. `page` in `meta` says which one the client got
- The second key in `order` gives posts with the same title a fixed order, so none of them appears on two pages
- For filters in one object, `GET /posts?filter[status]=draft`, declare `object :filter, default: {}` with `status` and `since` inside. With `default: {}` the service can read `params[:filter][:status]` even if there are no filters

## Create a record with nested data

`POST /posts` with an author and tags. The author is found by the address or created, and tags are shared between posts.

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

The models:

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
```

The client sends:

```json
{
  "post": {
    "title": "Hello",
    "content": "First post",
    "author": { "name": "Ann", "email": "Ann@example.com" },
    "tags": ["Ruby", "rails", "ruby "]
  }
}
```

The answer has the status 201:

```json
{
  "post": {
    "id": 1,
    "title": "Hello",
    "content": "First post",
    "status": "draft",
    "author": { "id": 1, "name": "Ann" },
    "tags": ["ruby", "rails"],
    "created_at": "2026-01-15T10:30:00.000Z"
  }
}
```

| The client sends | Answer |
|---|---|
| `author` without `email` | 422: `Attribute 'post.author.email' is required but was not provided or is empty` |
| `"tags": ["ruby", 5]` | 422: `Attribute 'post.tags[1]' must be a String, got Integer` |
| No `tags` | 201 with `"tags": []` |

The service returns the record itself, and Treaty reads the declared attributes from it. `tags` of a post are records too, and the client needs only their names, hence `computed:`.

If several contracts accept an author, move its attributes to an [entity](./attributes.md#entities).

## One service for two versions

If two versions differ only in names or in the shape of the data, their options are enough, see [One service for both versions](./versioning.md#one-service-for-both-versions). If they do different things, a lambda in `delegate_to` tells the service which version it works for.

Here an account of version 1 is active at once, and version 2 waits until the address is confirmed:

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
```

Both clients send the same to `POST /users`:

```json
{ "name": "Ann", "email": "ann@example.com" }
```

| Header | Answer |
|---|---|
| `X-Api-Version: 1` | 201: `{ "id": 1, "name": "Ann" }` |
| `X-Api-Version: 2` | 201: `{ "id": 2, "name": "Ann", "status": "unconfirmed" }` |

If the service needs data from the controller, the lambda takes them too: `->(params:, inventory:) { … }`.

When the versions have little in common, give each a service of its own, such as `Posts::V1::CreateService` and `Posts::V2::CreateService`. Then version 1 is removed together with its service, and version 2 does not change.

## A service of Servactory with data from the controller

`POST /posts/:post_id/comments` for a signed-in user. The service gets the user from the controller and refuses if comments are closed.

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

In the controller `current_user` is a method of your `ApplicationController`:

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
```

Ann sends to `POST /posts/1/comments`:

```json
{ "comment": { "text": "Thank you" } }
```

The answer has the status 201:

```json
{ "comment": { "id": 1, "text": "Thank you", "user": { "name": "Ann" } } }
```

| Case | Answer |
|---|---|
| Comments of the post are closed | 422: `Comments are closed` |
| There is no such post | 404: `Request rejected: Not Found` |

If the service is also used by an action without `provide`, add `required: false` to `input :inventory`. [Servactory](./contracts.md#servactory) describes what to do with `params` that can be empty.

## Test a contract that needs data from the controller

A test calls the contract without a controller and gives it the data that `provide` would. This one is for the contract and the service from the previous recipe:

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
```

```text
3 examples, 0 failures
```

- `post_id` is a string here, as it comes from the route
- The keys of nested hashes are symbols. [Calling a contract yourself](./contracts.md#calling-a-contract-yourself) says why this matters
- The test does not run the block of `treaty` in the controller. A request spec checks that the controller provides the right data and that the client gets the right status

A request spec for the same action. `sign_in` stands for the way your application signs users in:

```ruby
# spec/requests/comments_spec.rb
require "rails_helper"

RSpec.describe "Comments", type: :request do
  it "answers with 404 if there is no such post" do
    sign_in User.create!(name: "Ann")

    post "/posts/0/comments", params: { comment: { text: "Thank you" } }, headers: { "X-Api-Version" => "1" }, as: :json

    expect(response).to have_http_status(:not_found)
    expect(response.parsed_body).to eq("error" => { "message" => "Request rejected: Not Found" })
  end
end
```
