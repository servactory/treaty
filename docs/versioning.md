# Versioning

[← Back to Documentation](./README.md)

A contract can have several versions side by side. Each has its own request, response and service.

## Two Versions of a Contract

Version 1 returns the author as a string, version 2 as an object:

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

```ruby
# app/services/posts/show_service.rb
class Posts::ShowService
  def self.call(params:)
    { post: Post.find(params[:id]) }
  end
end
```

## Where the Version Comes From

Tell Treaty where to read the version. Without this setting every request gets the default one:

```ruby
# config/initializers/treaty.rb
Treaty::Engine.configure do |config|
  config.version = ->(controller) { controller.request.headers["X-Api-Version"] }
end

# X-Api-Version: 1 => 200: { "post": { "title": "Hello", "author_name": "Ann" } }
# X-Api-Version: 2 => 200: { "post": { "title": "Hello", "author": { "name": "Ann" } } }
# X-Api-Version: 3 => 404: Version 3 not found in treaty definition
# No header => 200: { "post": { "title": "Hello", "author_name": "Ann" } }
```

The version can be anywhere in the request:

| The client sends | `config.version` |
|---|---|
| `X-Api-Version: 2` | `->(controller) { controller.request.headers["X-Api-Version"] }` |
| `X-Api-Version: v2` | `->(controller) { controller.request.headers["X-Api-Version"].to_s.delete_prefix("v") }` |
| `GET /posts/1?version=2` | `->(controller) { controller.params[:version] }` |
| `GET /v2/posts/1`, with the route in `scope "v:version"` | `->(controller) { controller.params[:version] }` |
| `Accept: application/json; version=2` | `->(controller) { controller.request.headers["Accept"].to_s[/version=([\d.]+)/, 1] }` |

`nil` and a blank string mean the default version. To use another rule in a controller, define a private method `treaty_version`.

## Version Numbers

A version is a number, a string or an array:

| In the contract | Version |
|---|---|
| `version 1` | 1 |
| `version "1.10"` | 1.10. Without quotes Ruby reads it as 1.1 |
| `version "2.0.0.rc1"` or `version [2, 0, 0, :rc1]` | A version that comes before 2 |

Versions are compared as numbers: `2`, `2.0` and `2.0.0` are one version. There is no nearest match: if a contract has versions 1 and 2, a request for `2.0.1` gets 404.

### An Action That Has Not Changed

A version belongs to one contract, not to the whole API. A client that sends 2 gets 404 from a contract that has only version 1, so declare both:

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

# X-Api-Version: 1 => 200: { "tags": [{ "name": "ruby" }] }
# X-Api-Version: 2 => 200: { "tags": [{ "name": "ruby" }] }
```

## The Default Version

`default: true` marks the version for requests that name none. If no version has it, such a request gets 400.

A lambda is called on every such request. Here the default version changes on a certain day:

```ruby
version 1, default: -> { Date.current < Date.new(2027, 3, 1) } do
  response 204
  delegate_to -> {}
end

version 2, default: -> { Date.current >= Date.new(2027, 3, 1) } do
  response 204
  delegate_to -> {}
end

# No header, 2027-02-28 => version 1
# No header, 2027-03-01 => version 2
```

## `deprecated`

`deprecated` is not a warning: it switches the version off. Every request to it gets 410, and the service is not called.

| In the block of a version | The version is off |
|---|---|
| `deprecated true` | Always |
| `deprecated ENV["V1_OFF"] == "true"` | If it is `true` when the contract is loaded |
| `deprecated { Date.current >= Date.new(2027, 3, 1) }` | If the block returns anything but `false` and `nil` at the time of the request |

`deprecated { ENV["V1_OFF"] }` switches the version off with `V1_OFF=false` too, so compare with `"true"`.

From a certain day:

```ruby
version 1 do
  deprecated { Date.current >= Date.new(2027, 3, 1) }
  response 204
  delegate_to -> {}
end

# 2027-02-28 => 204
# 2027-03-01 => 410: Version 1 is deprecated and cannot be used
```

From a certain release of your application. Compare the numbers with `Gem::Version`, because as strings `"3.10.0"` comes before `"3.9.0"`:

```ruby
version 1 do
  deprecated { Gem::Version.new(ENV.fetch("RELEASE_VERSION", "0")) >= Gem::Version.new("3.10.0") }
  response 204
  delegate_to -> {}
end

# RELEASE_VERSION=3.9.0 => 204
# RELEASE_VERSION=3.10.0 => 410: Version 1 is deprecated and cannot be used
```

## Which Changes Break Clients

A change that breaks clients needs a new version. Make any other change in the version you have.

| Change in `request` | Breaks clients |
|---|---|
| Add an optional attribute, or a required one with `default:` | No |
| Make a required attribute optional | No |
| Add a value to `in:` | No |
| Add a required attribute, or make an optional one required | Yes |
| Rename an attribute or change its type | Yes |
| Remove an attribute | Yes, without an error: its value is dropped |
| Remove a value from `in:`, or add `format:` | Yes |
| Change the value of `default:` | Yes, if they rely on it |

| Change in `response` | Breaks clients |
|---|---|
| Add an attribute | No, if they ignore unknown names |
| Remove, rename or move an attribute, or change its type | Yes |
| Return `null` where there was always a value | Yes |
| Change the status | Yes |

## Adapt an Old Version with Options

Write the service for the latest version, and let the options of version 1 translate. Here version 2 renames `body` to `content` and adds a required `category`:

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

# Version 1
# { "title": "Hello", "body": "Text" } => { title: "Hello", content: "Text", category: "general" }
# The client gets { "id": 1, "body": "Text" }
#
# Version 2
# { "title": "Hello", "content": "Text", "category": "ruby" } => { title: "Hello", content: "Text", category: "ruby" }
# The client gets { "id": 2, "content": "Text", "category": "ruby" }
```

| Difference | Option in version 1 |
|---|---|
| Another name | [`as:`](./options.md#as) |
| A value that its clients do not send | [`default:`](./options.md#default) |
| Another shape, such as `author_name` | [`computed:`](./options.md#computed) |

If the versions do different things, [tell the service the version](./recipes.md#tell-the-service-the-version).

## Replacing a Version

Move the clients first: when a version is switched off, they get 410 at once.

1. Add version 2 and leave `default: true` at version 1.
2. Tell API clients what has changed. [`info`](./contracts.md#compare-two-versions) compares the attributes of two versions.
3. Wait until the [log](#who-still-uses-version-1) has neither `version=1` nor `version=default`.
4. Move `default: true` to version 2. A client that names no version now gets version 2.
5. Switch version 1 off with [`deprecated`](#deprecated). If somebody still needs it, remove the line.
6. Delete version 1. Requests to it then get 404.

### Who Still Uses Version 1

Write the version of every request to the log:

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

# API posts#show version=1 client=Example/3.1
# API posts#show version=default client=Example/2.0
```

`default` means that the client names no version and gets the default one.

## See Also

- [Contracts](./contracts.md) - Requests, responses, services and controllers
- [Attributes](./attributes.md) - Types, nested data and entities
- [Options](./options.md) - Checks and transformations of values
- [Errors](./errors.md) - Exceptions, statuses and translations
- [Recipes](./recipes.md) - Lists, nested data, Servactory and tests

[← Back to Documentation](./README.md)
