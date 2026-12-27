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
> **Development Status**: Treaty is under active development, and breaking changes may occur between minor versions (0.x). We recommend pinning the minor version in your Gemfile (e.g., `gem "treaty", "~> 0.20.0"`) until the 1.0 release.

## 📚 Documentation

Guides and reference are in [docs](./docs/README.md):

- [Contracts](./docs/contracts.md) - Requests, responses, services and controllers
- [Attributes](./docs/attributes.md) - Types, nested data and entities
- [Options](./docs/options.md) - Checks and transformations of values
- [Versioning](./docs/versioning.md) - Choosing, adding and removing versions
- [Errors](./docs/errors.md) - Exceptions, statuses and translations
- [Recipes](./docs/recipes.md) - Complete solutions for common tasks

## 💡 Why Treaty?

Treaty provides contracts for versioned APIs in Ruby on Rails:

- **Strict Types** - Enforce strict type checking for request and response data
- **API Versioning** - Manage multiple concurrent API versions
- **Unified Architecture** - Request blocks, response blocks, and Entity classes share the same validation system
- **Entity Classes** - Define reusable sets of attributes
- **Built-in Validation** - Validate incoming requests and outgoing responses automatically
- **Data Transformation** - Change values with `cast:`, `transform:`, `computed:`, `default:` and `as:`
- **Inventory System** - Pass controller-specific data to services
- **Deprecation Management** - Switch versions off, always or on a condition
- **Internationalization** - Translate error messages with I18n

## 🚀 Quick Start

### Installation

Add Treaty to your Gemfile:

```ruby
gem "treaty"
```

Run:

```bash
bundle install
```

### Define Treaty

Create a base class in `app/treaties/application_treaty.rb`:

```ruby
class ApplicationTreaty < Treaty::Action::Base
end
```

Create your first API contract in `app/treaties/posts/create_treaty.rb`:

```ruby
module Posts
  class CreateTreaty < ApplicationTreaty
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
end
```

Create the service in `app/services/posts/create_service.rb`:

```ruby
module Posts
  class CreateService
    def self.call(params:)
      { post: { id: SecureRandom.uuid, created_at: Time.current, **params[:post] } }
    end
  end
end
```

### Use in Controller

Define the treaty in your controller `app/controllers/posts_controller.rb`:

```ruby
class PostsController < ApplicationController
  # Treaty automatically:
  # 1. Validates incoming parameters according to request definition
  # 2. Calls Posts::CreateService with validated data
  # 3. Validates service response according to response definition
  # 4. Returns transformed data to client
  treaty :create
end
```

Return errors as JSON from `app/controllers/application_controller.rb`:

```ruby
class ApplicationController < ActionController::API
  rescue_from Treaty::Exceptions::Rejection do |error|
    render json: { error: { message: error.message } }, status: error.status
  end
end
```

Add the route to `config/routes.rb`:

```ruby
Rails.application.routes.draw do
  resources :posts, only: :create
end
```

Restart the server and send a request:

```bash
curl http://localhost:3000/posts \
  -H "Content-Type: application/json" \
  -d '{ "post": { "title": "Hello", "content": "First post" } }'

# {"post":{"id":"5f0c7a0e-3f0b-4c55-9d0e-0d1a4c1f7f52","title":"Hello","content":"First post","summary":null,"created_at":"2026-01-15T10:30:00.000Z"}}
```

## 🤝 Contributing

We welcome contributions! You can help by:

- Reporting bugs and suggesting features
- Writing code and improving documentation
- Reviewing pull requests
- Sharing your experience with Treaty

Please read our [Contributing Guide](./CONTRIBUTING.md) before submitting a pull request.

## 🙏 Acknowledgments

Thank you to all [contributors](https://github.com/servactory/treaty/graphs/contributors) who have helped make Treaty better!

## 📄 License

Treaty is available as open source under the terms of the [MIT License](./LICENSE).
