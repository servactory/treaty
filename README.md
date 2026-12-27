<div align="center">
  <h1>Treaty</h1>
  <p>A Ruby library for defining and managing REST API contracts with versioning support.</p>
</div>

<div align="center">

[![Gem Version](https://img.shields.io/gem/v/treaty.svg)](https://rubygems.org/gems/treaty)
[![Release Date](https://img.shields.io/github/release-date/servactory/treaty)](https://github.com/servactory/treaty/releases)
[![Gem Downloads](https://img.shields.io/gem/dt/treaty.svg)](https://rubygems.org/gems/treaty)
[![Ruby Version](https://img.shields.io/badge/Ruby-3.3%2B-red)](https://www.ruby-lang.org)

</div>

> [!WARNING]
> **Development Status**: Treaty is in the 0.x series, and until 1.0 a minor version (0.x) may contain breaking changes. Pin the minor version in your Gemfile: `gem "treaty", "~> 0.20.0"` accepts 0.20.1 but not 0.21.0.

## 📚 Documentation

- [Contracts](./docs/contracts.md) - what a contract consists of, how it is connected to a controller, what the service receives and returns
- [Attributes](./docs/attributes.md) - types, required and optional attributes, objects, arrays, entities, models in a response
- [Options](./docs/options.md) - `in`, `format`, `cast`, `transform`, `computed`, `default`, `as`, `if`, `unless` and your own error messages
- [Versioning](./docs/versioning.md) - where the version comes from, how to release a second version and switch off the first
- [Errors](./docs/errors.md) - what to rescue, statuses, what a message means, translations
- [Recipes](./docs/recipes.md) - complete solutions with requests and responses

## 💡 Why Treaty?

A contract is a Ruby class that describes one action of an API. It gives you:

- **Checks on both sides** - a request that does not match the contract is rejected before your service runs. An answer that does not match raises an error instead of reaching the client. Fields you have not declared are dropped in both directions.
- **Versions** - an action can have several versions side by side, each with its own request, response and service.
- **Data transformation** - `cast:`, `default:`, `as:` and other options convert, fill in and rename values, so the service gets a `Date` instead of `"2025-01-15"`.
- **Controller data for services** - `provide :current_user` hands the service what only the controller knows. It is computed when the service first asks for it.
- **Deprecation** - `deprecated` switches a version off, at once or on a condition such as a date. Its clients get 410 with an explanation.

## 🚀 Quick Start

This example adds `POST /posts` to an application whose controllers inherit from `ActionController::API`. With `ActionController::Base`, Rails rejects the request below because it has no CSRF token. The example needs no database.

### Install

Treaty requires Ruby 3.3 or later and Rails 7.1 or later. Add it to your Gemfile and run `bundle install`:

```ruby
gem "treaty", "~> 0.20.0"
```

### Describe the action

All contracts of the application inherit from one class:

```ruby
# app/treaties/application_treaty.rb
class ApplicationTreaty < Treaty::Action::Base
end
```

The contract says what the client sends, what it gets back and which service does the work:

```ruby
# app/treaties/posts/create_treaty.rb
class Posts::CreateTreaty < ApplicationTreaty
  version 1, default: true do
    request do
      object :post do
        string :title
        string :content
        string :summary, :optional
      end
    end

    response 201 do
      object :post do
        string :id
        string :title
        string :content
        string :summary
        time :created_at
      end
    end

    delegate_to Posts::CreateService
  end
end
```

Attributes of a request are required unless marked `:optional`. Attributes of a response are optional: if the service leaves one out, the client gets `null`.

### Write the service

The service receives the checked data in `params:`, with symbols for keys, and returns a hash in the shape of `response`:

```ruby
# app/services/posts/create_service.rb
class Posts::CreateService
  def self.call(params:)
    { post: { id: SecureRandom.uuid, created_at: Time.current, **params[:post] } }
  end
end
```

It can return a model too: `{ post: Post.create!(params[:post]) }`. Treaty reads the declared attributes from the record, so the record must have all of them: without a column `summary` the answer is 500, not `null`. A numeric `id` is declared as `integer :id`.

### Connect the controller

`treaty :create` defines the action `create` and finds `Posts::CreateTreaty` by the name of the controller:

```ruby
# app/controllers/posts_controller.rb
class PostsController < ApplicationController
  treaty :create
end
```

```ruby
# config/routes.rb
Rails.application.routes.draw do
  resources :posts, only: :create
end
```

When a request is rejected, Treaty raises `Treaty::Exceptions::Rejection`. Its message is written for the client, so one handler is enough for all actions:

```ruby
# app/controllers/application_controller.rb
class ApplicationController < ActionController::API
  rescue_from Treaty::Exceptions::Rejection do |error|
    render json: { error: { message: error.message } }, status: error.status
  end
end
```

### Send a request

Restart the server so that Rails finds `app/treaties` and `app/services`, then create a post:

```bash
curl http://localhost:3000/posts \
  -H "Content-Type: application/json" \
  -d '{ "post": { "title": "Hello", "content": "First post", "admin": true } }'
```

The answer has the status 201. `admin` is not in the contract, so the service has not seen it:

```json
{
  "post": {
    "id": "5f0c7a0e-3f0b-4c55-9d0e-0d1a4c1f7f52",
    "title": "Hello",
    "content": "First post",
    "summary": null,
    "created_at": "2026-01-15T10:30:00.000Z"
  }
}
```

Without `title` the service is not called, and the client gets 422:

```json
{
  "error": {
    "message": "Attribute 'post.title' is required but was not provided or is empty"
  }
}
```

All requests go to `version 1` because it is the default one. To let clients choose, [tell Treaty where to read the version](./docs/versioning.md#where-the-version-comes-from). This is the setting `version`. There is one more, `attribute_nesting_level`, the [limit of nesting](./docs/attributes.md#nesting). Both are optional and are set in an initializer.

## 🤝 Contributing

Bug reports, ideas and pull requests are welcome. The [Contributing Guide](./CONTRIBUTING.md) explains how to run the checks and send a change.

## 🙏 Acknowledgments

Thank you to all [contributors](https://github.com/servactory/treaty/graphs/contributors) to Treaty.

## 📄 License

Treaty is available as open source under the terms of the [MIT License](./LICENSE).
