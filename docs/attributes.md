# Attributes

An attribute is one named value of a request, a response or an [entity](#entities). It has a type, and [options](./options.md) check the value or change it. This page describes the types, what is required, nested data, entities and what a service may return in place of a hash.

A contract with attributes on both sides:

```ruby
# app/treaties/posts/create_treaty.rb
class Posts::CreateTreaty < ApplicationTreaty
  version 1, default: true do
    request do
      object :post do
        string :title
        string :summary, :optional

        array :tags, :optional do
          string :_self
        end
      end
    end

    response 201 do
      object :post do
        integer :id
        string :title
        time :created_at
      end
    end

    delegate_to Posts::CreateService
  end
end
```

The other examples are shorter. A comment under `request` shows what the client sends and what the service receives, or the status and the message of the error. Under `response` it shows what the service returns and what the client gets. The message of a 500 is in the log, the client does not see it:

```ruby
request do
  string :title
end

# { "title": "Hello" } => { title: "Hello" }
# { "title": 5 } => 422: Attribute 'title' must be a String, got Integer
```

```ruby
response 200 do
  string :title
end

# { title: "Hello" } => { "title": "Hello" }
# { title: 5 } => 500: Posts::ShowTreaty, version 1, response: Attribute 'title' must be a String, got Integer
```

## Types

| Type | Accepts | The client gets |
|---|---|---|
| `string` | `String` | `"Hello"` |
| `integer` | `Integer` | `7` |
| `boolean` | `true`, `false` | `true` |
| `date` | `Date`, but not `DateTime` | `"2026-03-01"` |
| `time` | `Time`, `ActiveSupport::TimeWithZone` | `"2026-03-01T10:30:00.000Z"` |
| `datetime` | `DateTime`, `ActiveSupport::TimeWithZone`, but not `Time` | `"2026-03-01T10:30:00.000+00:00"` for a `DateTime` |
| [`object`](#objects) | `Hash`, in a response also [an object with fields](#models-and-other-objects) | An object |
| [`array`](#arrays) | `Array`, in a response also an object with the method `to_ary`, such as a relation of `ActiveRecord`, but not a `Set` | An array |

The type is checked, and nothing is converted by itself: `"7"` and `7.0` are not an `integer`, `"true"` is not a `boolean`, and the symbol `:draft` is not a `string`. A value of a wrong type is rejected, whether the attribute is required or not. The option [`cast:`](#dates-and-strings-from-the-url) converts.

`Time.current` and the timestamps of a model are `ActiveSupport::TimeWithZone`, so both `time` and `datetime` accept them.

A name is a symbol. The method `attribute` takes the type as an argument, for a type that is known only when the code runs:

```ruby
request do
  { name: :string, age: :integer }.each { |name, type| attribute name, type }
end

# { "name": "Ann", "age": 30 } => { name: "Ann", age: 30 }
```

### Dates and strings from the URL

JSON has no dates, and everything in the route and in the query string is a string. In a request declare the type that is sent, and [`cast:`](./options.md#cast) gives the service the type it needs. For `GET /posts?page=2&since=2026-03-01`:

```ruby
request do
  string :page, :optional, cast: :integer, default: 1
  string :since, :optional, cast: :date
end

# { "page": "2", "since": "2026-03-01" } => { page: 2, since: Date.new(2026, 3, 1) }
# { "page": "two" } => 422: Cast failed for attribute 'page' from 'string' to 'integer'
```

With `integer :page` the same request would be rejected: `Attribute 'page' must be an Integer, got String`.

### Fractional numbers

There is no type for them. In a request accept a string and convert it with [`transform:`](./options.md#transform). In a response build the value with [`computed:`](./options.md#computed), whose result may be of any type:

```ruby
request do
  string :price, transform: ->(value:) { BigDecimal(value) }
end

# { "price": "9.99" } => { price: BigDecimal("9.99") }
# { "price": "cheap" } => 422: Transform failed for attribute 'price'
```

```ruby
response 200 do
  object :product do
    string :price, computed: ->(product:) { product[:price].to_s }
  end
end

# { product: { price: BigDecimal("9.99") } } => { "product": { "price": "9.99" } }
```

### Files

There is no type for an uploaded file. `string :file` and `object :file, type: Hash` reject it with 422. Leave the file out of the contract, and let the controller hand it to the service with [`provide`](./contracts.md#provide):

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
```

The contract does not check this file, so the service has to: whether it was sent, its size and its type. A [`Failure`](./errors.md#refuse-from-your-own-code) is a 422 with your text. The other fields of the form are declared in `request` as usual.

## Required and optional

| Where the attribute is declared | Without `:required` and `:optional` it is |
|---|---|
| `request` | Required |
| An entity, on any side | Required |
| `response` | Optional |

A request comes from outside. If something is missing in it, the client has made a mistake and should learn about it, so you mark what may be left out. An answer comes from your own code, and an error in it is a 500 for a client who did nothing wrong, so you mark the attributes without which the answer makes no sense. An entity has the same rule on both sides, the strict one.

`:required` and `:optional` change the rule for one attribute:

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
# { title: "Hello" } => 500: Posts::ShowTreaty, version 1, response: Attribute 'id' is required but was not provided or is empty
```

### Missing and empty values

A required attribute must be filled. What counts as filled is the same in a request and in a response:

| Value | Required | Optional |
|---|---|---|
| Not sent | Error | In a request the service does not get the key. In a response the client gets `null` |
| `null`, `nil` | Error | Stays `nil` |
| `""` in a `string`, `[]`, `{}` | Error | Stays as it is |
| `" "`, `0`, `false` | Accepted | Accepted |

So a service can tell "not sent" from "sent as `null`", for example to clear a field in an update:

```ruby
request do
  string :title, :optional
  string :summary, :optional
end

# { "summary": null } => { summary: nil }
```

An attribute with [`default:`](./options.md#default) or [`computed:`](./options.md#computed) does not have to be sent, even if it is required.

### A list that can be empty

An empty array does not fill a required attribute. In an [entity](#entities) attributes are required, so declare a list that can be empty as `:optional`. `ApplicationEntity` is the [base class](./contracts.md#files-and-class-names) of your entities:

```ruby
# app/entities/posts/show/response_entity.rb
class Posts::Show::ResponseEntity < ApplicationEntity
  string :title

  array :tags, :optional do
    string :_self
  end
end
```

```ruby
response 200, Posts::Show::ResponseEntity

# { title: "Hello", tags: ["ruby"] } => { "title": "Hello", "tags": ["ruby"] }
# { title: "Hello", tags: [] } => { "title": "Hello", "tags": [] }
```

With `array :tags` and no `:optional`, the second answer would be a 500: `Attribute 'tags' is required but was not provided or is empty`.

### Undeclared keys

Keys that the contract does not declare are dropped on both sides, on every level. This is not an error:

```ruby
request do
  object :post do
    string :title
  end
end

# { "post": { "title": "Hello", "admin": true }, "debug": 1 } => { post: { title: "Hello" } }
```

## Objects

`object` puts attributes under one name. An error names the attribute with its full path:

```ruby
request do
  object :post do
    string :title

    object :author do
      string :name
      string :email, :optional
    end
  end
end

# { "post": { "title": "Hello", "author": { "name": "Ann" } } } => { post: { title: "Hello", author: { name: "Ann" } } }
# { "post": { "title": "Hello", "author": { "email": "ann@example.com" } } } => 422: Attribute 'post.author.name' is required but was not provided or is empty
# { "post": { "title": "Hello", "author": "Ann" } } => 422: Attribute 'post.author' must be a Hash (object), got String
```

An optional object may be missing, but if it is there, its own required attributes are too:

```ruby
request do
  object :author, :optional do
    string :name
  end
end

# {} => {}
# { "author": {} } => 422: Attribute 'author.name' is required but was not provided or is empty
```

### Any hash

An object always lists its attributes. Without them the contract is not loaded:

```ruby
request do
  object :settings
end

# Treaty::Exceptions::Definition: Attribute 'settings' has no fields. Declare them in a block, or accept any hash with `object :settings, type: Hash`
```

If the contract does not know what is inside, say so with `type: Hash`. The hash goes through as it is:

```ruby
request do
  object :settings, type: Hash
end

# { "settings": { "theme": { "color": "red" } } } => { settings: { "theme" => { "color" => "red" } } }
# { "settings": "red" } => 422: Attribute 'settings' must be a Hash (object), got String
```

Only the names that you declare become symbols. In a controller the inside of such a hash answers to both, `settings[:theme]` and `settings["theme"]`.

## Arrays

The block of an `array` describes its element. For a list of values it is one attribute called `:_self`:

```ruby
request do
  array :tags do
    string :_self
  end
end

# { "tags": ["ruby", "rails"] } => { tags: ["ruby", "rails"] }
# { "tags": ["ruby", 5] } => 422: Attribute 'tags[1]' must be a String, got Integer
# { "tags": ["ruby", ""] } => 422: Attribute 'tags[1]' is required but was not provided or is empty
# { "tags": "ruby" } => 422: Attribute 'tags' must be an Array, got String
```

Rails removes `null` from the arrays in `params`, so in a controller `["ruby", null]` arrives as `["ruby"]`.

The options of `:_self` apply to every element: `string :_self, in: %w[ruby rails]`. It takes all of them except `as:`, `if:` and `unless:`.

For a list of objects the block lists their attributes:

```ruby
request do
  array :authors do
    string :name
    string :email, :optional
  end
end

# { "authors": [{ "name": "Ann" }, { "name": "Bob" }] } => { authors: [{ name: "Ann" }, { name: "Bob" }] }
# { "authors": [{ "name": "Ann" }, {}] } => 422: Attribute 'authors[1].name' is required but was not provided or is empty
```

A block has either `:_self` or named attributes, not both. An array of arrays is an `array :_self` in the block.

If the whole body of a request is an array, such as `[1, 2]`, Rails puts it into `params` under the name `_json`. Declare it as `array :_json`, and [`as:`](./options.md#as) gives it a better name for the service.

For a list of any hashes use `type: Hash` here as well:

```ruby
request do
  array :rows do
    object :_self, type: Hash
  end
end

# { "rows": [{ "a": 1 }, { "b": [2] }] } => { rows: [{ "a" => 1 }, { "b" => [2] }] }
```

An empty hash among the elements is an error, because the element is required. Write `object :_self, :optional, type: Hash` to accept it.

This element cannot come from an entity with `use_entity`: in the root of an entity `object :_self` is a group. The whole `array :rows` can.

## A group of attributes: `object :_self`

Outside of an array `object :_self` adds no level to the data: its attributes stand where the group does. A group is needed when several attributes depend on one condition or are optional together. In all other cases declare them directly, without a group.

With [`if:` or `unless:`](./options.md#if-and-unless) the condition covers all attributes of the group:

```ruby
request do
  string :plan, in: %w[free paid]

  object :_self, if: ->(plan:) { plan == "paid" } do
    string :card_number
    string :card_holder
  end
end

# { "plan": "free" } => { plan: "free" }
# { "plan": "paid", "card_number": "4242", "card_holder": "Ann" } => { plan: "paid", card_number: "4242", card_holder: "Ann" }
# { "plan": "paid" } => 422: Attribute 'card_number' is required but was not provided or is empty
```

An `:optional` group accepts either none of its attributes or all required ones:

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

A group takes no other options.

## Nesting

An attribute can stand inside of up to five objects and arrays. A group counts as one of them. A contract that goes deeper is not loaded: `Nesting level 6 exceeds maximum allowed level of 5`. An initializer changes the limit:

```ruby
# config/initializers/treaty.rb
Treaty::Engine.configure do |config|
  config.attribute_nesting_level = 7
end
```

## Entities

An entity is a class with attributes, for structures that several contracts or several places of one contract share:

```ruby
# app/entities/shared/author_entity.rb
class Shared::AuthorEntity < ApplicationEntity
  string :name
  string :bio, :optional
end
```

It can be a whole side of a contract, `request Posts::Create::RequestEntity` or `response 201, Posts::Create::ResponseEntity`. An entity and a block of the same side add up, see [`request`](./contracts.md#request).

### `use_entity`

`use_entity` takes the attributes of an entity into an `object` or an `array`:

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
# { "title": "Hello", "author": { "name": "Ann" }, "reviewers": [{ "bio": "Editor" }] } => 422: Attribute 'reviewers[0].name' is required but was not provided or is empty
```

The attributes keep their options. They also stay required in a `response`, so the service has to return the `name` of every author.

### Adding attributes to an entity

The block of an `object` or an `array` holds either attributes or entities, one or several, but not both. To add attributes to an entity, inherit from it. The subclass has all attributes of the parent, and it can declare one of them again in its own way:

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

# { author: { name: "Ann", email: "ann@example.com", bio: "Editor" } } => { "author": { "name": "Ann", "bio": "Editor", "email": "ann@example.com" } }
# { author: { name: "Ann", email: "ann@example.com" } } => 500: Posts::ShowTreaty, version 1, response: Attribute 'author.bio' is required but was not provided or is empty
```

`Shared::AuthorEntity` stays as it was, and `bio` is still optional in it. An attribute from a group of the parent, `object :_self`, cannot be declared again.

In the root of a `request`, a `response` or an entity `use_entity` and attributes can stand together.

## Models and other objects

In a response an object may stand in place of a hash: a model, a `Struct`, a `Data`, a decorator or an object of your own class. Treaty reads the declared attributes from it and nothing else:

```ruby
response 200 do
  object :post do
    integer :id
    string :title

    object :author do
      string :name
    end
  end
end

# { post: Post.first } => { "post": { "id": 1, "title": "Hello", "author": { "name": "Ann" } } }
```

`author` is an association here, and the client gets only the name. A lambda that returns the model itself gives the client all its columns, like `render json: author`:

```ruby
response 200 do
  object :post do
    string :title
    string :author, computed: ->(post:) { post.author }
  end
end

# { post: Post.first } => { "post": { "title": "Hello", "author": { "id": 1, "name": "Ann", "email": "ann@example.com", "phone": "555-0100" } } }
```

If the lambda is needed to find the model, put a block next to it, and the attributes are chosen again:

```ruby
response 200 do
  object :post do
    string :title

    object :writer, computed: ->(post:) { post.author } do
      string :name
    end
  end
end

# { post: Post.first } => { "post": { "title": "Hello", "writer": { "name": "Ann" } } }
```

A relation is an array:

```ruby
response 200 do
  array :posts do
    string :title

    object :author do
      string :name
    end
  end
end

# { posts: Post.includes(:author) } => { "posts": [{ "title": "Hello", "author": { "name": "Ann" } }] }
```

Every author is read from its post, so load them in advance with `includes`, as you would in a view.

How the attributes are read:

- An attribute is a public method of the object or a column of the record. Treaty calls each of them once, whatever the method does: `create_author`, which Rails defines for an association, creates a record if the response declares an attribute with this name
- Methods that every Ruby object or every record has, such as `hash`, `errors` or `destroy`, are not attributes
- The types are the same as for a hash. The `id` of a model is an `integer`; for a string write `integer :id, cast: :string`
- An attribute that the object does not have is an error, even with `:optional` or `default:`. If it is there but is `nil`, the usual rules apply

```ruby
response 200 do
  object :post do
    string :titel
  end
end

# { post: { title: "Hello" } } => { "post": { "titel": null } }
# { post: Post.first } => 500: Posts::ShowTreaty, version 1: Attribute 'post.titel' cannot be read, Post has no field 'titel'
```

The service can also return an object as the whole answer, see [What the service returns](./contracts.md#what-the-service-returns).

### The class of an object

`type:` with a class accepts only its objects:

```ruby
response 200 do
  object :author, type: User do
    string :name
  end
end

# { author: User.first } => { "author": { "name": "Ann" } }
# { author: Post.first } => 500: Posts::ShowTreaty, version 1, response: Attribute 'author' must be User, got Post
# { author: { name: "Ann" } } => 500: Posts::ShowTreaty, version 1, response: Attribute 'author' must be User, got Hash
```

Subclasses are accepted too, and a module accepts every object that includes it. The attributes are listed here as well. In a request there are only hashes, so a class there is an error of the contract. [`type`](./options.md#type) describes the option as a whole.

## Mistakes in a declaration

A mistake in a contract or in an entity raises an error when the class is loaded, before any request:

| Declaration | Error |
|---|---|
| `string "title"` | `Attribute name must be a Symbol, got String: "title"` |
| `strng :title` | `undefined method 'strng'` with the hint `Did you mean?  string` |
| `string :title, :requird` | `Unknown helpers for attribute 'title': :requird. Known helpers: :required, :optional` |
| `string :title` twice | `Attribute 'title' is already declared at <file>:<line>` |
| `string(:title) { string :en }` | `Attribute 'title' of type 'string' cannot have a block. Blocks are only supported for: object, array` |
| `array :rows` | `` Attribute 'rows' has no elements. Declare them in a block, or accept any hashes with `array(:rows) { object :_self, type: Hash }` `` |

The second one is a `NoMethodError`, the others are `Treaty::Exceptions::Definition`.
