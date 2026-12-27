# Treaty Documentation

Treaty is a Ruby library for defining and managing REST API contracts with versioning support. Treaty requires Ruby 3.3 or later and Rails 7.1 or later.

If you are new to Treaty, begin with the [Quick Start](../README.md#-quick-start).

## What Treaty Does

- **Describes an API** - One class holds the request and the response of an action
- **Keeps versions** - Several versions of a contract work side by side
- **Checks data** - Wrong requests and wrong responses are both rejected
- **Transforms data** - Options convert, compute, fill in and rename values
- **Calls your code** - A service gets only the data that the contract declares
- **Switches versions off** - An old version answers 410, at once or from a certain day

## Key Concepts

- **Contract** - A class that describes one action of a controller
- **Version** - A request, a response and a service under one number
- **Attribute** - A named value with a type
- **Option** - A check or a transformation of an attribute
- **Entity** - A set of attributes that several contracts can use
- **Service** - Your code that does the work and returns the data for the response
- **Inventory** - Data that a controller passes to the service

## Contents

- [Contracts](./contracts.md) - Requests, responses, services and controllers
- [Attributes](./attributes.md) - Types, nested data and entities
- [Options](./options.md) - Checks and transformations of values
- [Versioning](./versioning.md) - Choosing, adding and removing versions
- [Errors](./errors.md) - Exceptions, statuses and translations
- [Recipes](./recipes.md) - Complete solutions for common tasks

## Quick Example

A contract and the controller that uses it. `ApplicationTreaty` and the handler of errors come from the [Quick Start](../README.md#-quick-start).

```ruby
# app/treaties/posts/create_treaty.rb
class Posts::CreateTreaty < ApplicationTreaty
  version 1, default: true do
    request do
      string :title
      string :status, in: %w[draft published], default: "draft"
    end

    response 201 do
      integer :id
      string :title
      string :status
    end

    delegate_to ->(params:) { Post.create!(params) }
  end
end
```

```ruby
# app/controllers/posts_controller.rb
class PostsController < ApplicationController
  treaty :create
end

# { "title": "Hello" } => 201: { "id": 1, "title": "Hello", "status": "draft" }
# { "title": 5 } => 422: Attribute 'title' must be a String, got Integer
```

## Links

- [GitHub Repository](https://github.com/servactory/treaty)
- [Releases](https://github.com/servactory/treaty/releases)
- [RubyGems](https://rubygems.org/gems/treaty)
