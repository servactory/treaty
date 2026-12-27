# Versioning

A contract can have several versions side by side, each with its own request, response and service. Every request goes to one of them. This page describes how the version is chosen, which changes need a new one, and how to release a second version and remove the first.

A contract with two versions. The first one gives the name of the author as a string, the second one as an object:

```ruby
# app/treaties/posts/show_treaty.rb
class Posts::ShowTreaty < ApplicationTreaty
  version 1, default: true do
    request do
      string :id, cast: :integer
    end

    response 200 do
      object :post do
        string :title
        string :author_name, computed: ->(post:) { post.author.name }
      end
    end

    delegate_to Posts::ShowService
  end

  version 2 do
    request do
      string :id, cast: :integer
    end

    response 200 do
      object :post do
        string :title

        object :author do
          string :name
        end
      end
    end

    delegate_to Posts::ShowService
  end
end
```

Both versions use one service:

```ruby
# app/services/posts/show_service.rb
class Posts::ShowService
  def self.call(params:)
    { post: Post.find(params[:id]) }
  end
end
```

## Where the version comes from

Treaty does not look for a version in a request by itself. Until you say where it is, every request gets the default version. Say it in an initializer:

```ruby
# config/initializers/treaty.rb
Treaty::Engine.configure do |config|
  config.version = ->(controller) { controller.request.headers["X-Api-Version"] }
end
```

| Request | Answer |
|---|---|
| `GET /posts/1` with `X-Api-Version: 1` | `{ "post": { "title": "Hello", "author_name": "Ann" } }` |
| `GET /posts/1` with `X-Api-Version: 2` | `{ "post": { "title": "Hello", "author": { "name": "Ann" } } }` |
| `GET /posts/1` | The same as for version 1, the default one |
| `GET /posts/1` with `X-Api-Version: 3` | 404: `Version 3 not found in treaty definition` |

The lambda gets the controller, so the version can be anywhere in the request:

| The client sends | `config.version` |
|---|---|
| `X-Api-Version: 2` | `->(controller) { controller.request.headers["X-Api-Version"] }` |
| `X-Api-Version: v2` | `->(controller) { controller.request.headers["X-Api-Version"].to_s.delete_prefix("v") }` |
| `GET /posts/1?version=2` | `->(controller) { controller.params[:version] }` |
| `GET /v2/posts/1`, with the route in `scope "v:version"` | `->(controller) { controller.params[:version] }` |
| `Accept: application/json; version=2` | `->(controller) { controller.request.headers["Accept"].to_s[/version=([\d.]+)/, 1] }` |

Any object with the method `call` will do in place of a lambda. If it returns `nil` or a blank string, the request gets the default version.

A controller that needs a rule of its own overrides `treaty_version`:

```ruby
# app/controllers/internal/posts_controller.rb
class Internal::PostsController < ApplicationController
  treaty :show, Posts::ShowTreaty

  private

  def treaty_version = "2"
end
```

## Numbers

| In the contract | Version |
|---|---|
| `version 1` | 1 |
| `version "1.10"` | 1.10. Write a number with a dot as a string: Ruby reads `version 1.10` as 1.1 |
| `version "2.0.0.rc1"`, `version [2, 0, 0, :rc1]` | A version that comes before 2 |

Versions are compared as numbers and not as text, so `2`, `2.0` and `2.0.0` are one version. A contract cannot have it twice: `Version 2.0 is already declared as 2 at <file>:<line>`.

A request gets exactly the version it names. If the contract has only 1 and 2, then `2.0.1`, `3` and `v2` are all answered with 404. If clients send a letter with the number, remove it in `config.version`, as in the [table above](#where-the-version-comes-from).

### An action that has not changed

A version belongs to one contract, not to the whole API. A client that sends `X-Api-Version: 2` with every request gets 404 from a contract that has only version 1. Either clients name the version for each action, or every contract has all versions. Versions that do not differ are declared together:

```ruby
# app/treaties/tags/index_treaty.rb
class Tags::IndexTreaty < ApplicationTreaty
  [1, 2].each do |number|
    version number, default: number == 1 do
      response 200 do
        array :tags do
          string :name
        end
      end

      delegate_to -> { { tags: Tag.order(:name) } }
    end
  end
end
```

## The default version

`default: true` marks the version for requests that name none. There can be one, and two are an error when the contract is loaded: `Posts::ShowTreaty: Versions 1 and 2 are both the default. Only one version can be the default`. If there is none, a request without a version is answered with 400: `Specified version is required for validation`.

When you move `default: true` to another version, all clients that name none get the other contract at once.

`default:` can also be a lambda, for example to move the default version on a certain day:

```ruby
version 1, default: -> { Date.current < Date.new(2027, 3, 1) } do
  response 204
  delegate_to -> {}
end

version 2, default: -> { Date.current >= Date.new(2027, 3, 1) } do
  response 204
  delegate_to -> {}
end
```

The lambdas run on every request that names no version, and each has to return `true` or `false`. If two versions are the default at the same moment, the answer is 500, and the log has the message above.

## `deprecated`

`deprecated` switches a version off. It is not a warning: from this moment every request to the version is answered with 410 and `Version 1 is deprecated and cannot be used`, and the service is not called. Do not add it while clients still use the version.

| In the block of a version | When it is computed |
|---|---|
| `deprecated true` | The version is off |
| `deprecated Date.current >= Date.new(2027, 3, 1)` | Once, when the contract is loaded. If the application started in February, the version works until the next restart |
| `deprecated { Date.current >= Date.new(2027, 3, 1) }` | On every request to this version |

A value has to be `true` or `false`: `deprecated ENV["V1_OFF"]` is an error, write `deprecated ENV["V1_OFF"] == "true"`. A block may return anything, and `nil` and `false` mean that the version works.

A version does not change after it is loaded, so a block cannot keep a value in a variable of its own: `deprecated { @off ||= … }` raises `FrozenError`, and the answer is 500.

A version with both `default: true` and `deprecated true` is not loaded. If the default version is switched off by a block, clients that name no version get 410 too.

## Which changes break clients

A change that breaks clients needs a new version. Any other one is made in the version that is already there.

| Change in `request` | Breaks clients |
|---|---|
| An optional attribute is added, or a required one with `default:` | No |
| A required attribute is added, or an optional one becomes required | Yes |
| A required attribute becomes optional | No |
| An attribute is renamed or gets another type | Yes |
| An attribute is removed | Yes, and silently: the request is accepted, and what the client sends is dropped |
| `in:` gets another value | No |
| `in:` loses a value, or `format:` is added | Yes |
| `default:` gets another value | Yes, for those who rely on it |

| Change in `response` | Breaks clients |
|---|---|
| An attribute is added | No, if clients ignore names they do not know |
| An attribute is removed, renamed, moved into an object or gets another type | Yes |
| An attribute that was always filled can be `null` | Yes |
| The status is another one | Yes |

## One service for both versions

A service can work with the names and the shape of the last version, and the options of the first version translate for it. Here version 2 has renamed `body` to `content` and added the required `category`:

```ruby
# app/treaties/posts/create_treaty.rb
class Posts::CreateTreaty < ApplicationTreaty
  version 1, default: true do
    request do
      string :title
      string :body, as: :content
      string :category, default: "general"
    end

    response 201 do
      integer :id
      string :content, as: :body
    end

    delegate_to Posts::CreateService
  end

  version 2 do
    request do
      string :title
      string :content
      string :category
    end

    response 201 do
      integer :id
      string :content
      string :category
    end

    delegate_to Posts::CreateService
  end
end
```

```ruby
# app/services/posts/create_service.rb
class Posts::CreateService
  def self.call(params:)
    Post.create!(params)
  end
end
```

| Version | The client sends | The service receives | The client gets |
|---|---|---|---|
| 1 | `{ "title": "Hello", "body": "Text" }` | `{ title: "Hello", content: "Text", category: "general" }` | `{ "id": 2, "body": "Text" }` |
| 2 | `{ "title": "Hello", "content": "Text", "category": "ruby" }` | `{ title: "Hello", content: "Text", category: "ruby" }` | `{ "id": 3, "content": "Text", "category": "ruby" }` |

| Difference between the versions | Option in version 1 |
|---|---|
| Another name | [`as:`](./options.md#as) |
| A value that clients of version 1 do not send | [`default:`](./options.md#default) |
| Another shape, such as `author_name` in place of `author` | [`computed:`](./options.md#computed), as in the contract at the beginning of this page |

If the versions differ in what they do and not only in their data, see [One service for two versions](./recipes.md#one-service-for-two-versions).

## Release a second version and remove the first

The order matters: the clients move first, and only then the old version is switched off.

### 1. Add version 2

Declare it next to version 1 and leave `default: true` where it is. Clients that name no version notice nothing, those that send `X-Api-Version: 2` get the new contract.

### 2. Move the clients

Let the authors of the clients know what has changed. `summary` in each version is a place for it in the contract, and [`info`](./contracts.md#compare-two-versions) can compare the attributes of two versions.

### 3. Find out who still uses version 1

Write the version of every request to the log. `treaty_version` returns what `config.version` has read:

```ruby
# app/controllers/application_controller.rb
class ApplicationController < ActionController::API
  before_action :log_version

  private

  def log_version
    version = treaty_version.presence || "default"

    logger.info "API #{controller_path}##{action_name} version=#{version} client=#{request.user_agent}"
  end
end
```

```text
API posts#show version=1 client=Example/3.1
API posts#show version=default client=Example/2.0
```

Look for both: `default` is version 1 as well. If your clients sign in, the number of the account says more than `User-Agent`. If your application collects metrics, count requests by `version` here in place of the line in the log.

### 4. Make version 2 the default one

When all clients name a version, move `default: true` to version 2. You can also remove it altogether, and a client that forgets the version gets 400 instead of a contract it does not expect.

### 5. Switch version 1 off

On a certain day, in `config.time_zone`:

```ruby
version 1 do
  deprecated { Date.current >= Date.new(2027, 3, 1) }
  response 204
  delegate_to -> {}
end
```

With a certain release of your application:

```ruby
version 1 do
  deprecated { Gem::Version.new(ENV.fetch("RELEASE_VERSION", "0")) >= Gem::Version.new("3.10.0") }
  response 204
  delegate_to -> {}
end
```

Compare numbers of releases with `Gem::Version`. Strings are compared by characters, and `"3.10.0" >= "3.9.0"` is `false`.

Those who have not moved get 410 with an explanation. If one of them turns out to be important, remove `deprecated`, and the version works again.

### 6. Remove version 1

Delete its block from the contract, and its service if nothing else uses it. After that a request to version 1 is answered with 404 instead of 410.
