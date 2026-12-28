# Contracts

[← Back to Documentation](./README.md)

A contract is a class that describes one action of a controller: its request, its response and its service. The [Quick Start](../README.md#-quick-start) shows how to set up the first one.

## Parts of a Contract

The contract, its service and the controller that uses it:

```ruby
# app/treaties/posts/index_treaty.rb
class Posts::IndexTreaty < ApplicationTreaty
  version 1, default: true do
    summary "Posts of the current user"

    request do
      string :status, :optional, in: %w[draft published]
    end

    response 200 do
      array :posts do
        integer :id
        string :title
      end
    end

    delegate_to Posts::IndexService
  end
end
```

```ruby
# app/services/posts/index_service.rb
class Posts::IndexService
  def self.call(params:, inventory:)
    posts = inventory.current_user.posts
    posts = posts.where(status: params[:status]) if params.key?(:status)

    { posts: posts }
  end
end
```

```ruby
# app/controllers/posts_controller.rb
class PostsController < ApplicationController
  treaty :index do
    provide :current_user
  end
end

# GET /posts?status=draft => 200: { "posts": [{ "id": 1, "title": "Hello" }] }
```

| In the contract | What it says |
|---|---|
| [`version`](./versioning.md) | The number of the version. A contract has one or several |
| `summary` | What the version is for. Only [`info`](#info) shows it |
| [`deprecated`](./versioning.md#deprecated) | The version is switched off |
| [`request`](#request) | What the client sends |
| [`response`](#response) | The status and what the client gets. Required |
| [`delegate_to`](#delegate_to) | The service that does the work. Required |

A mistake in a contract raises `Treaty::Exceptions::Definition` when the class is loaded. In production the application does not start. If the message is about a second declaration that is not in the file, see [A File That Failed to Load](./attributes.md#a-file-that-failed-to-load). With a mistake in `provide`, a missing service method or a wrong class name in a string the client gets 500.

## Files and Class Names

| File | Class |
|---|---|
| `app/treaties/application_treaty.rb` | `ApplicationTreaty < Treaty::Action::Base` |
| `app/treaties/posts/create_treaty.rb` | `Posts::CreateTreaty < ApplicationTreaty` |
| `app/services/posts/create_service.rb` | `Posts::CreateService` |
| `app/entities/application_entity.rb` | `ApplicationEntity < Treaty::Entity::Base` |
| `app/entities/posts/create/request_entity.rb` | `Posts::Create::RequestEntity < ApplicationEntity` |

Treaty finds a contract by the names of the controller and the action:

| Controller and action | Contract |
|---|---|
| `PostsController`, `create` | `Posts::CreateTreaty` |
| `PostsController`, `bulk_update` | `Posts::BulkUpdateTreaty` |
| `Admin::PostsController`, `create` | `Admin::Posts::CreateTreaty` |

Name services and [entities](./attributes.md#entities) as you like. `ApplicationTreaty` and `ApplicationEntity` are the place for methods that all contracts or entities need.

A subclass of an entity inherits its attributes. A subclass of a contract does not inherit its versions.

Restart the server after you create `app/treaties`: Rails looks for new directories in `app/` only when it starts.

## The Path of a Request

| Step | Status if it fails |
|---|---|
| 1. Find the contract | 500 |
| 2. Choose the [version](./versioning.md) | 400, 404 or 410. [Your code](./errors.md#refuse-from-your-own-code) can add 422 or 500 |
| 3. Check and convert `params` | 422. A [lambda](./errors.md#when-a-lambda-fails) can add 500 |
| 4. Call the service | 500, or the status of a [refusal](./errors.md#refuse-from-your-own-code) |
| 5. Check and convert what the service returned | 500 |
| 6. Render JSON with the status from `response` | |

A failure ends the request. The [error handler](./errors.md#answer-the-client) tells the client why, except with 500.

Undeclared attributes are dropped on both sides, nested ones too:

```ruby
# app/treaties/events/create_treaty.rb
class Events::CreateTreaty < ApplicationTreaty
  version 1, default: true do
    request do
      string :title
      string :starts_on, cast: :date
    end

    response 201 do
      integer :id
      string :title
      date :starts_on
    end

    delegate_to Events::CreateService
  end
end

# The client sends     { "title": "Meetup", "starts_on": "2026-03-01", "admin": true }
# The service receives { title: "Meetup", starts_on: Date.new(2026, 3, 1) }
# The service returns  { id: 1, title: "Meetup", starts_on: Date.new(2026, 3, 1), owner_id: 7 }
# The client gets      { "id": 1, "title": "Meetup", "starts_on": "2026-03-01" }
```

`before_action` and `rescue_from` work as usual. Set headers and cookies in `after_action`, which does not run if the request fails.

## `request`

Declare everything the service needs, also from the route and the query string. Values arrive from there as strings, so convert them with [`cast:`](./options.md#cast):

```ruby
request do
  string :id, cast: :integer
  string :notify, :optional, cast: :boolean

  object :post do
    string :title
  end
end

# PATCH /posts/7?notify=true, { "post": { "title": "Hello" } }
# => { id: 7, notify: true, post: { title: "Hello" } }
```

[Attributes](./attributes.md) are required unless marked `:optional`. Without `request` the service gets `params: {}`.

Several `request` are merged. Here they extend an entity with `title`:

```ruby
request Posts::Create::RequestEntity

request do
  string :captcha
end

# { "title": "Hello", "captcha": "x7k2" } => { title: "Hello", captcha: "x7k2" }
```

## `response`

A version has one status, a number or a name such as `:created`:

```ruby
response 201 do
  object :post do
    integer :id, :required
    string :title
  end
end

# { post: { id: 1 } } => 201: { "post": { "id": 1, "title": null } }
```

| Form | The client gets |
|---|---|
| `response 201, Posts::Create::ResponseEntity` | The attributes of the entity |
| `response 200` | `{}` |
| `response 204` | An empty body |

Attributes in a block are optional unless marked `:required`: the client gets `null` for those the service left out. In an entity they are [required](./attributes.md#required-and-optional).

Several `response` with the same status are merged.

The response is always an object, so a list needs a name: `array :posts`.

## `delegate_to`

| Form | What is called |
|---|---|
| `delegate_to Posts::CreateService` | `Posts::CreateService.call` |
| `delegate_to Posts::CreateService => :perform` | `Posts::CreateService.perform` |
| `delegate_to Posts::CreateService, :perform` | The same |
| `delegate_to "Posts::CreateService"` | `Posts::CreateService.call`. The class is loaded on a request |
| `delegate_to "posts/create_service"` | The same |
| `delegate_to ->(params:) { … }` | The lambda |

For a [Servactory](#servactory) service it is always `call!`.

A lambda is enough when the work fits in a line:

```ruby
delegate_to ->(params:) { { post: Post.create!(params[:post]) } }
```

## What the Service Receives

`params:` is a hash of checked attributes with symbols for keys. An optional attribute that the client did not send is not in it.

`inventory:` holds what the controller [provides](#provide). Without `provide` it is not passed.

| Method | Receives |
|---|---|
| `call(params:)` | `params:` |
| `call(params:, inventory:)` | Both. Without `provide` it fails |
| `call(params:, inventory: nil)` | Both, or only `params:` without `provide` |
| `call(**arguments)` or `call(arguments)` | Everything there is |
| `call` | Nothing |

`call(...)` receives `inventory:` too, even if the code behind it does not accept it. In such a service write `def self.call(params:) = new(params:).call`.

### Servactory

A [Servactory](https://github.com/servactory/servactory) service receives the arguments it has inputs for. Here every attribute of the request is optional, so `params` is optional too:

```ruby
# app/services/posts/search_service.rb
class Posts::SearchService < Servactory::Base
  input :params, type: Hash, required: false
  input :inventory, type: Treaty::Action::Executor::Inventory

  output :data, type: Hash

  make :search

  private

  def search
    outputs.data = { posts: inputs.inventory.current_user.posts.where(inputs.params) }
  end
end
```

## What the Service Returns

The service returns a hash or an object with the attributes from `response`:

```ruby
response 200 do
  integer :id
  string :title
end

delegate_to -> { Post.find(1) }

# => { "id": 1, "title": "Hello" }
```

| The service returns | The client gets |
|---|---|
| A hash | Its values, `null` for a missing key |
| A [model or another object](./attributes.md#models-and-other-objects) | Its attributes. A missing one is an error |
| A Servactory result with the output `data` | What is in `data` |
| A Servactory result without it | The outputs |
| Your own `Struct` or `Data` with the field `data` | Only what is in `data`. For all fields return `to_h` |
| `nil`, an array or a string | 500, unless `response` has no attributes |

`data` of a model is an ordinary attribute.

## `treaty` in a Controller

`treaty :create` defines the action `create`. The second argument names a contract that has another name:

```ruby
# app/controllers/posts_controller.rb
class PostsController < ApplicationController
  treaty :create
  treaty :update, Contracts::EditPost
end
```

```ruby
# app/controllers/admin/posts_controller.rb
class Admin::PostsController < PostsController
end
```

| Action | Contract |
|---|---|
| `create` in `PostsController` | `Posts::CreateTreaty` |
| `create` in `Admin::PostsController` | `Admin::Posts::CreateTreaty`. If there is none, `Posts::CreateTreaty` |
| `update` in both | `Contracts::EditPost` |

To use another rule, define a private method `treaty_class_name`:

```ruby
def treaty_class_name
  "Contracts::Posts::#{action_name.camelize}"
end

# create => Contracts::Posts::Create
```

With `ActionController::Base`, Rails refuses a POST without a CSRF token. For an API without cookies inherit from `ActionController::API` or call `skip_forgery_protection`.

## `provide`

A service does not see the controller. The block of `treaty` lists what the service can ask for:

```ruby
# app/controllers/posts_controller.rb
class PostsController < ApplicationController
  treaty :index do
    provide :current_user
    provide :posts, from: :published_posts
    provide :host, from: -> { request.host }
    provide :limit, from: 10
  end

  private

  def published_posts
    current_user.posts.where(status: "published")
  end
end

# inventory.current_user.name => "Ann"
# inventory.posts.pluck(:title) => ["Hello"]
# inventory.host => "localhost"
# inventory.limit => 10
```

| Source | Value |
|---|---|
| No `from:` | The method of the controller with this name |
| A symbol | This method of the controller, which can be private |
| A lambda | What it returns. It runs in the controller |
| Anything else | The value itself. With `nil`, such as an unset `ENV["LIMIT"]`, the client gets 500 |

The service reads a value as `inventory.posts`, or all of them with `inventory.to_h`.

A source runs when its value is first read, and only once.

The block itself does not see the controller. Write `from: :published_posts`, not `from: published_posts`, and put conditions in a method or a lambda.

## Calling a Contract Yourself

`call!` runs a contract without a controller, in a job or the console. In a test it needs `require "rails_helper"`:

```ruby
result = Events::CreateTreaty.call!(version: "1", params: { title: "Meetup", starts_on: "2026-03-01" })

result.data    # => { id: 1, title: "Meetup", starts_on: Date.new(2026, 3, 1) }
result.status  # => 201
result.version # => Gem::Version.new("1")
```

`version: nil` means the default version. A refusal and a failure raise the same [exceptions](./errors.md) as in a controller.

Build the data for `inventory:` with the same `provide`:

```ruby
factory = Treaty::Action::Inventory::Factory.new(:index)
factory.provide :current_user, from: user

Posts::IndexTreaty.call!(version: "1", params: {}, inventory: factory.collection)
```

Write the keys of nested hashes as symbols. Lambdas in `computed:`, `if:` and `unless:` get these hashes as you passed them, so `post[:title]` does not find `"title"`.

## `info`

`info` describes a contract as data:

```ruby
version = Posts::IndexTreaty.info.versions.first

version.keys
# => [:version, :segments, :default, :summary, :deprecated, :executor, :request, :response]

version[:summary]
# => "Posts of the current user"

version[:request][:attributes][:status]
# => {
#      type: :string,
#      options: {
#        required: { is: false, message: nil },
#        inclusion: { in: ["draft", "published"], message: nil }
#      },
#      attributes: {}
#    }
```

`attributes` holds the nested attributes in the same form. An entity has them in `Posts::Create::RequestEntity.info.attributes`.

### Build a Description of the API

```ruby
Rails.application.eager_load!

ApplicationTreaty.descendants.each do |contract|
  contract.info.versions.each do |version|
    puts "#{contract.name}, version #{version[:version]}: #{version[:summary]}"

    version[:request][:attributes].each do |name, attribute|
      required = attribute[:options][:required][:is] ? "required" : "optional"
      puts "  #{name} (#{attribute[:type]}, #{required})"
    end
  end
end

# Posts::IndexTreaty, version 1: Posts of the current user
#   status (string, optional)
```

### Check the Structure in a Test

```ruby
# spec/treaties/posts/index_treaty_spec.rb
require "rails_helper"

RSpec.describe Posts::IndexTreaty do
  it "keeps the attributes that clients of version 1 rely on" do
    version = described_class.info.versions.find { |candidate| candidate[:version] == "1" }

    expect(version.dig(:response, :attributes, :posts, :attributes).keys).to include(:id, :title)
  end
end

# 1 example, 0 failures
```

### Compare Two Versions

Here version 2 adds `tags` to the response:

```ruby
first, second = Posts::CreateTreaty.info.versions.map do |version|
  version.dig(:response, :attributes, :post, :attributes).keys
end

second - first # => [:tags]
first - second # => []
```

## See Also

- [Attributes](./attributes.md) - Types, nested data and entities
- [Options](./options.md) - Checks and transformations of values
- [Versioning](./versioning.md) - Choosing, adding and removing versions
- [Errors](./errors.md) - Exceptions, statuses and translations
- [Recipes](./recipes.md) - Lists, nested data, Servactory and tests

[← Back to Documentation](./README.md)
