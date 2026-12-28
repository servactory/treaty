# Attributes

[← Back to Documentation](./README.md)

An attribute is a named value of a request, a response or an [entity](#entities). It has a type and can have [options](./options.md).

## Declaring Attributes

In a request a comment shows what the client sends and what the service receives:

```ruby
request do
  string :title
end

# { "title": "Hello" } => { title: "Hello" }
# { "title": 5 } => 422: Attribute 'title' must be a String, got Integer
```

In a response it shows what the service returns and what the client gets. The text after `500:` goes to the log:

```ruby
response 200 do
  string :title
end

# { title: "Hello" } => { "title": "Hello" }
# { title: 5 } => 500: Posts::ShowTreaty, version 1, response: Attribute 'title' must be a String, got Integer
```

Attributes that are not declared are [dropped](./contracts.md#the-path-of-a-request) on both sides.

## Types

| Type | Accepts | The client gets |
|---|---|---|
| `string` | `String`, but not `Symbol` | `"Hello"` |
| `integer` | `Integer`, but not `7.0` | `7` |
| `boolean` | `true`, `false` | `true` |
| `date` | `Date`, but not `DateTime` | `"2026-03-01"` |
| `time` | `Time`, `ActiveSupport::TimeWithZone` | `"2026-03-01T10:30:00.000Z"` |
| `datetime` | `DateTime`, `ActiveSupport::TimeWithZone`, but not `Time` | `"2026-03-01T10:30:00.000+00:00"` |
| [`object`](#objects) | `Hash`, in a response also [an object](#models-and-other-objects) | `{ "name": "Ann" }` |
| [`array`](#arrays) | `Array`, in a response also a relation of `ActiveRecord` | `["ruby", "rails"]` |

`Time.current` and `created_at` of a model are `ActiveSupport::TimeWithZone`. In UTC the client gets them with `Z`, from a `datetime` too.

A value of another type is an error, also for an optional attribute. To convert it, use [`cast:`](./options.md#cast).

If the type is known only when the code runs, write `attribute :title, type` with `type = :string`.

### Dates and Numbers from the URL

Values from the route and the query string are strings, and JSON has no dates, so declare a `string` and convert it. For `GET /posts?page=2&since=2026-03-01`:

```ruby
request do
  string :page, :optional, cast: :integer, default: 1
  string :since, :optional, cast: :date
end

# { "page": "2", "since": "2026-03-01" } => { page: 2, since: Date.new(2026, 3, 1) }
# { "page": "two" } => 422: Cast failed for attribute 'page' from 'string' to 'integer'
```

### Fractional Numbers

There is no type for them. Accept a string and convert it with [`transform:`](./options.md#transform):

```ruby
request do
  string :price, transform: ->(value:) { BigDecimal(value) }
end

# { "price": "9.99" } => { price: BigDecimal("9.99") }
# { "price": "cheap" } => 422: Transform failed for attribute 'price'
```

In a response build the value with [`computed:`](./options.md#computed):

```ruby
response 200 do
  object :product do
    string :price, computed: ->(product:) { product[:price].to_s }
  end
end

# { product: { price: BigDecimal("9.99") } } => { "product": { "price": "9.99" } }
```

### Files

There is no type for an uploaded file. Pass it to the service with [`provide`](./contracts.md#provide) and check it there:

```ruby
# app/controllers/photos_controller.rb
class PhotosController < ApplicationController
  treaty :create do
    provide :file, from: -> { params[:file] }
  end
end
```

```ruby
# app/services/photos/create_service.rb
class Photos::CreateService
  def self.call(inventory:)
    file = inventory.file
    raise Treaty::Exceptions::Failure, "Choose a file" unless file.is_a?(ActionDispatch::Http::UploadedFile)

    { name: file.original_filename, size: file.size }
  end
end

# A file => 201: { "name": "cat.png", "size": 3 }
# No file => 422: Choose a file
```

## Required and Optional

| Declared in | Without `:required` and `:optional` |
|---|---|
| `request` | Required |
| An entity, also in a response | Required |
| `response` | Optional |

A missing attribute in a request is the client's mistake, and the client gets 422. In a response it is yours, and the client gets 500, so mark as `:required` only what the client cannot do without:

```ruby
request do
  string :title
  string :summary, :optional
end

# { "title": "Hello" } => { title: "Hello" }
# { "summary": "Short" } => 422: Attribute 'title' is required but was not provided or is empty
```

```ruby
response 200 do
  integer :id, :required
  string :title
end

# { id: 1 } => { "id": 1, "title": null }
# {} => 500: Posts::ShowTreaty, version 1, response: Attribute 'id' is required but was not provided or is empty
```

### Missing and Empty Values

| Value | Required | Optional |
|---|---|---|
| Not sent | Error | The service does not get the key, the client gets `null` |
| `null`, `nil` | Error | Stays `nil` |
| `""` in a `string`, `[]`, `{}` | Error | Stays as it is |
| `" "`, `0`, `false` | Accepted | Accepted |

Mark a list that can be empty as `:optional`, above all in an entity for a response: otherwise the client gets 500 when the service returns `[]`.

An attribute with [`default:`](./options.md#default) or [`computed:`](./options.md#computed) does not have to be sent.

## Objects

`object` puts attributes under one name. Errors show the full path:

```ruby
request do
  object :post do
    string :title

    object :author, :optional do
      string :name
    end
  end
end

# { "post": { "title": "Hello", "author": { "name": "Ann" } } } => { post: { title: "Hello", author: { name: "Ann" } } }
# { "post": { "title": "Hello" } } => { post: { title: "Hello" } }
# { "post": { "title": "Hello", "author": {} } }
# => 422: Attribute 'post.author.name' is required but was not provided or is empty
```

### Any Hash

`type: Hash` without a block accepts any hash and passes it on as it is:

```ruby
request do
  object :settings, type: Hash
end

# { "settings": { "theme": { "color": "red" } } } => { settings: { "theme" => { "color" => "red" } } }
# { "settings": "red" } => 422: Attribute 'settings' must be a Hash (object), got String
```

In a controller both `settings[:theme]` and `settings["theme"]` work.

## Arrays

The block describes one element. In a list of values its name is `:_self`:

```ruby
request do
  array :tags do
    string :_self
  end
end

# { "tags": ["ruby", "rails"] } => { tags: ["ruby", "rails"] }
# { "tags": ["ruby", 5] } => 422: Attribute 'tags[1]' must be a String, got Integer
```

In a list of objects the block has their attributes:

```ruby
request do
  array :authors do
    string :name
    string :email, :optional
  end
end

# { "authors": [{ "name": "Ann" }, { "name": "Bob" }] } => { authors: [{ name: "Ann" }, { name: "Bob" }] }
# { "authors": [{ "name": "Ann" }, {}] }
# => 422: Attribute 'authors[1].name' is required but was not provided or is empty
```

| The client sends | Declaration |
|---|---|
| A list of any hashes | `array(:rows) { object :_self, type: Hash }` |
| A list of lists | `array(:rows) { array(:_self) { integer :_self } }` |
| A body that is a list, `[1, 2]` | `array(:_json) { integer :_self }`. Rails gives it this name |

Rails removes `null` from arrays: `["ruby", null]` arrives as `["ruby"]`.

## `object :_self`

Outside an array `object :_self` is a group: it adds no level to the data. Use it only to make several attributes conditional or optional together.

Conditional, with [`if:` or `unless:`](./options.md#if-and-unless):

```ruby
request do
  string :plan, in: %w[free paid]

  object :_self, if: ->(plan:) { plan == "paid" } do
    string :card_number
    string :card_holder
  end
end

# { "plan": "free" } => { plan: "free" }
# { "plan": "paid", "card_number": "4242", "card_holder": "Ann" }
# => { plan: "paid", card_number: "4242", card_holder: "Ann" }
# { "plan": "paid" } => 422: Attribute 'card_number' is required but was not provided or is empty
```

Optional, where the client sends either nothing or everything required:

```ruby
request do
  object :_self, :optional do
    string :card_number
    string :card_holder
  end
end

# {} => {}
# { "card_number": "4242" } => 422: Attribute 'card_holder' is required but was not provided or is empty
```

## Nesting

An attribute can have up to five objects, arrays and groups around it. To change the limit:

```ruby
# config/initializers/treaty.rb
Treaty::Engine.configure do |config|
  config.attribute_nesting_level = 7
end
```

## Entities

An entity is a class with attributes that several contracts share:

```ruby
# app/entities/shared/author_entity.rb
class Shared::AuthorEntity < ApplicationEntity
  string :name
  string :bio, :optional
end
```

It can describe a whole [request](./contracts.md#request) or [response](./contracts.md#response), or a part of it.

### `use_entity`

`use_entity` adds the attributes of an entity:

```ruby
request do
  string :title

  object :author do
    use_entity Shared::AuthorEntity
  end

  array :reviewers, :optional do
    use_entity Shared::AuthorEntity
  end
end

# { "title": "Hello", "author": { "name": "Ann" } } => { title: "Hello", author: { name: "Ann" } }
# { "title": "Hello", "author": { "name": "Ann" }, "reviewers": [{ "bio": "Editor" }] }
# => 422: Attribute 'reviewers[0].name' is required but was not provided or is empty
```

### Adding Attributes to an Entity

The block of an `object` or an `array` has either attributes or entities, not both. To add attributes or to change some, inherit from the entity:

```ruby
# app/entities/shared/author_with_email_entity.rb
class Shared::AuthorWithEmailEntity < Shared::AuthorEntity
  string :email
  string :bio
end
```

```ruby
response 200 do
  object :author do
    use_entity Shared::AuthorWithEmailEntity
  end
end

# { author: { name: "Ann", email: "ann@example.com", bio: "Editor" } }
# => { "author": { "name": "Ann", "bio": "Editor", "email": "ann@example.com" } }
# { author: { name: "Ann", email: "ann@example.com" } }
# => 500: Posts::ShowTreaty, version 1, response: Attribute 'author.bio' is required but was not provided or is empty
```

`Shared::AuthorEntity` does not change: its `bio` is still optional.

## Models and Other Objects

In a response a model, a `Struct`, a `Data` or an object of your own class can replace a hash. The client gets only the declared attributes:

```ruby
response 200 do
  array :posts do
    integer :id
    string :title

    object :author do
      string :name
    end
  end
end

# { posts: Post.includes(:author) } => { "posts": [{ "id": 1, "title": "Hello", "author": { "name": "Ann" } }] }
```

An attribute is a public method or a column. If there is none, it is an error, even with `:optional`:

```ruby
response 200 do
  object :post do
    string :titel
  end
end

# { post: { title: "Hello" } } => { "post": { "titel": null } }
# { post: Post.first }
# => 500: Posts::ShowTreaty, version 1: Attribute 'post.titel' cannot be read, Post has no field 'titel'
```

Methods that every object or record has, such as `hash` or `errors`, are not attributes.

If a lambda returns a model, choose its attributes in a block. Without the block the client gets all its columns:

```ruby
response 200 do
  object :post do
    object :writer, computed: ->(post:) { post.author } do
      string :name
    end
  end
end

# { post: Post.first } => { "post": { "writer": { "name": "Ann" } } }
```

The whole response can be an object too, see [What the Service Returns](./contracts.md#what-the-service-returns).

### The Class of an Object

In a response [`type:`](./options.md#type) accepts only objects of a class or a module:

```ruby
response 200 do
  object :author, type: User do
    string :name
  end
end

# { author: User.first } => { "author": { "name": "Ann" } }
# { author: Post.first } => 500: Posts::ShowTreaty, version 1, response: Attribute 'author' must be User, got Post
```

## Mistakes in a Declaration

A mistake raises `Treaty::Exceptions::Definition` when the class is loaded:

| Message | What to do |
|---|---|
| `Attribute name must be a Symbol, got String: "title"` | Write `string :title` |
| `undefined method 'strng'` | Correct the type. This one is a `NoMethodError` |
| `Unknown helpers for attribute 'title': :requird. …` | Write `:required` or `:optional` |
| `Attribute 'title' is already declared at …` | Remove one of the two. If there is only one, the file [failed to load](#a-file-that-failed-to-load) earlier |
| `Attribute 'title' of type 'string' cannot have a block. …` | Remove the block, or declare an `object` |
| `Attribute 'settings' has no fields. …` | Add a block, or accept [any hash](#any-hash) |
| `Attribute 'rows' has no elements. …` | Describe the [element](#arrays) in a block |
| `Nesting level 6 exceeds maximum allowed level of 5` | Remove a level, or change the [limit](#nesting) |

### A File That Failed to Load

When a file fails to load, Ruby loads it into the same class again on the next use. What the first load declared is still there, and an error about it hides the first one:

```ruby
# app/entities/posts/post_entity.rb
class Posts::PostEntity < ApplicationEntity
  string :title
  strng :body
end

# First request => 500: undefined method 'strng' for class Posts::PostEntity
# Next requests => 500: Attribute 'title' is already declared at …/post_entity.rb:2
```

For `title` in `object :_self` the message is `Attributes 'title' and 'title' have the same result name 'title'. …`, for a contract `Version 1 is already declared as 1 at …`.

Correct the first error, it is in the log. If there is nothing to correct, for example after a lost connection, restart the application.

## See Also

- [Contracts](./contracts.md) - Requests, responses, services and controllers
- [Options](./options.md) - Checks and transformations of values
- [Versioning](./versioning.md) - Choosing, adding and removing versions
- [Errors](./errors.md) - Exceptions, statuses and translations
- [Recipes](./recipes.md) - Lists, nested data, Servactory and tests

[← Back to Documentation](./README.md)
