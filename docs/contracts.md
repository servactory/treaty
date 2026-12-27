# Contracts

A contract is a class that describes one action of a controller: what the client sends, what it gets back and which service does the work. The [Quick Start](../README.md#-quick-start) builds the first one step by step. This page describes the parts of a contract and what happens on a request.

A contract:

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

`in:` is one of the [options](./options.md) of an attribute, here the list of values that are accepted.

Its service:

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

`inventory:` holds what the controller [provides](#provide). `posts` is a relation of `ActiveRecord`, and Treaty reads it as an array.

The controller, where `current_user` is a method of your `ApplicationController`:

```ruby
# app/controllers/posts_controller.rb
class PostsController < ApplicationController
  treaty :index do
    provide :current_user
  end
end
```

`GET /posts?status=draft` returns 200:

```json
{ "posts": [{ "id": 1, "title": "Hello" }] }
```

## Files and class names

| File | Class |
|---|---|
| `app/treaties/application_treaty.rb` | `ApplicationTreaty < Treaty::Action::Base` |
| `app/treaties/posts/create_treaty.rb` | `Posts::CreateTreaty < ApplicationTreaty` |
| `app/treaties/admin/posts/create_treaty.rb` | `Admin::Posts::CreateTreaty < ApplicationTreaty` |
| `app/services/posts/create_service.rb` | `Posts::CreateService` |
| `app/entities/application_entity.rb` | `ApplicationEntity < Treaty::Entity::Base` |
| `app/entities/posts/create/request_entity.rb` | `Posts::Create::RequestEntity < ApplicationEntity` |
| `app/entities/shared/author_entity.rb` | `Shared::AuthorEntity < ApplicationEntity` |

Only the name of a contract matters to Treaty: it is made of the name of the controller without `Controller` and the name of the action.

| Controller and action | Contract |
|---|---|
| `PostsController`, `create` | `Posts::CreateTreaty` |
| `PostsController`, `bulk_update` | `Posts::BulkUpdateTreaty` |
| `Admin::PostsController`, `create` | `Admin::Posts::CreateTreaty` |

A contract can have another name, see [`treaty` in a controller](#treaty-in-a-controller).

You name services and entities yourself, and the contract refers to them. An [entity](./attributes.md#entities) is a set of attributes that several contracts share.

`ApplicationTreaty` and `ApplicationEntity` are the place for methods that all your contracts or entities need. A subclass of a contract does not inherit its versions, a subclass of an entity inherits its attributes.

Rails looks for new directories in `app/` only when it starts, so restart the server after you create `app/treaties`.

## The path of a request

| Step | What happens | If it fails |
|---|---|---|
| 1 | The action finds the contract | 500 |
| 2 | Treaty reads the version from the request and chooses it in the contract | 400 if the request names none and there is no default one, 404 if there is no such version, 410 if it is deprecated |
| 3 | `params` are checked against `request`. Declared attributes are converted, the rest are dropped | 422. If a lambda of the contract fails, it can also be 500 or the status Rails has for the exception, see [When a lambda fails](./errors.md#when-a-lambda-fails) |
| 4 | The service is called once | 422 if it refuses, the status Rails has for the exception, such as 404 for `ActiveRecord::RecordNotFound`, otherwise 500 |
| 5 | What the service returned is checked against `response`. Declared attributes are converted, the rest are dropped | 500 |
| 6 | The controller renders the result as JSON with the status from `response` | |

A failure ends the request, so the service never sees data that the contract has rejected. [Errors](./errors.md#answer-the-client) describes the exceptions behind these statuses.

The action is an ordinary one: `before_action` and `rescue_from` work as usual. A contract describes only the status and the body of the answer, so set a header or a cookie in `after_action`. It does not run if the request is refused or fails.

Here is one request on its way through this contract, where [`cast:`](./options.md#cast) turns a string into a date:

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
```

| Step | Data |
|---|---|
| The client sends | `{ "title": "Meetup", "starts_on": "2026-03-01", "admin": true }` |
| The service receives | `{ title: "Meetup", starts_on: Date.new(2026, 3, 1) }` |
| The service returns | `{ id: 1, title: "Meetup", starts_on: Date.new(2026, 3, 1), owner_id: 7 }` |
| The client gets | `{ "id": 1, "title": "Meetup", "starts_on": "2026-03-01" }` |

## `version`

A contract has one or several versions, and every request goes to one of them. [Versioning](./versioning.md) explains how it is chosen. The block of a version can have:

| Method | What it says | Required | Written twice |
|---|---|---|---|
| `summary` | What the version is for | No | Error |
| `deprecated` | That the version is [switched off](./versioning.md#deprecated) | No | Error |
| `request` | What the client sends | No | Adds up |
| `response` | The status and what the client gets | Yes | Adds up if the status is the same, otherwise an error |
| `delegate_to` | Which service does the work | Yes | Error |

A mistake in a contract raises `Treaty::Exceptions::Definition` when the class is loaded. In production, where Rails loads all classes at once, the application does not start. In development you see the error on the first request to this contract.

### `summary`

```ruby
summary "Posts with tags"
```

The text is for the people who read the contract and for the tools that read [`info`](#info). Clients do not get it.

### `request`

Declares [attributes](./attributes.md) in a block, with an entity or with both. They are required unless marked `:optional`.

The service gets only what is declared. Without `request`, or with an empty block, it gets `params: {}` whatever the client sends.

Treaty reads all `params` of the controller, so what comes from the route and from the query string is declared here as well. For `PATCH /posts/7?notify=true`:

```ruby
request do
  string :id, cast: :integer
  string :notify, :optional, cast: :boolean

  object :post do
    string :title
  end
end
```

With the body `{ "post": { "title": "Hello" } }` the service gets `{ id: 7, notify: true, post: { title: "Hello" } }`. Numbers and booleans in the route and in the query string arrive as strings, hence `cast:`.

Several `request` add up. This lets a contract extend an entity, which itself stays the same:

```ruby
request Posts::Create::RequestEntity

request do
  string :captcha
end
```

The same attribute in both is an error: `Attribute 'captcha' is already declared at <file>:<line>`.

### `response`

Declares the status and the attributes of the answer. The status is a number or a name that Rack knows, such as `:created`. The attributes are optional unless marked `:required`: the client gets `null` for those that the service left out. In an entity it is the other way round, they are required unless marked `:optional`.

```ruby
response 200 do
  object :post do
    integer :id, :required
    string :title
  end
end

response 201, Posts::Create::ResponseEntity

response 204
```

These are three separate examples: a version has only one status. The statuses of errors are not declared here, they come from [exceptions](./errors.md#answer-the-client).

A version without `response` is an error: ``Response is not defined for version 1. Add `response 200 do ... end`, or `response 204` for an empty body``.

`response 204` needs no block. If a `response` declares no attributes, Treaty does not read what the service returned, and with a status other than 204 the client gets `{}`.

The answer is always an object, so a list needs a name: `array :posts`.

## `delegate_to`

| Form | What is called |
|---|---|
| `delegate_to Posts::CreateService` | `Posts::CreateService.call` |
| `delegate_to Posts::CreateService => :perform` | `Posts::CreateService.perform` |
| `delegate_to Posts::CreateService, :perform` | The same |
| `delegate_to "Posts::CreateService"` | `Posts::CreateService.call`, and the class is loaded only on a request |
| `delegate_to "posts/create_service"` | The same: a name with `/` is turned into the name of a class |
| `delegate_to ->(params:) { … }` | The lambda |

A service of [Servactory](#servactory) is always called with `call!`. A module with the method works like a class.

A lambda is enough when the work fits in a line:

```ruby
delegate_to ->(params:) { { post: Post.create!(params[:post]) } }
```

If there is no such class, `delegate_to Posts::CreateService` raises `NameError` when the contract is loaded. A class named by a string is looked up only on a request, and so is the method in every form. If one of them is missing, the answer is 500, and the log says ``Posts::CreateTreaty, version 1: Executor class `Posts::CreateService` not found`` or `Posts::CreateTreaty, version 1: Method 'perform' not found in class 'Posts::CreateService'`.

## What the service receives

There are two arguments:

- `params:` - a hash with the attributes from `request`, checked and converted. Their names are symbols, and an optional attribute that the client did not send is not in it
- `inventory:` - the data from [`provide`](#provide). It is passed only if the controller provides anything

The service gets only the arguments it accepts:

| Method | Receives |
|---|---|
| `call(params:)` | `params:` |
| `call(params:, inventory:)` | Both. Without `provide` the call fails with `ArgumentError`, and the answer is 500 |
| `call(params:, inventory: nil)` | Both, or only `params:` without `provide` |
| `call(**arguments)` | Everything there is |
| `call(arguments)` | Everything there is, as one hash |
| `call` | Nothing |

`(...)` accepts everything as well, even if the code behind it does not:

```ruby
class Posts::ArchiveService
  def self.call(...) = new(...).call

  def initialize(params:)
    @params = params
  end

  def call = { id: @params[:id] }
end
```

As soon as the controller provides something, `new` gets `inventory:` too and raises `ArgumentError`. Name the argument, and the service gets `params:` only:

```ruby
def self.call(params:) = new(params:).call
```

### Servactory

[Servactory](https://github.com/servactory/servactory) is a separate gem for writing services, and Treaty works without it. A service of Servactory gets the arguments it has inputs for:

```ruby
class Posts::SearchService < Servactory::Base
  input :params, type: Hash, required: false, default: {}
  input :inventory, type: Treaty::Action::Executor::Inventory

  output :data, type: Hash

  make :search

  private

  def search
    outputs.data = { posts: inputs.inventory.current_user.posts.where(inputs.params) }
  end
end
```

Add `required: false` to `inventory` if the action may provide nothing.

> [!WARNING]
> Servactory takes an empty hash for a missing value. If all attributes of a request are optional and the client sends none, the service gets `params: {}`, and `input :params, type: Hash` fails with ``Required input `params` is missing``. The client gets 500. Write `required: false, default: {}`, as above.

## What the service returns

The answer is what the service returned: a hash, a model or another object with the attributes from `response`. If the result has a method `data`, the answer is what this method returns. The rule is the same for Servactory, a class and a lambda, so these three versions of `delegate_to` give the client the same answer.

A service of Servactory with the output `data`, `delegate_to Posts::CountService`:

```ruby
class Posts::CountService < Servactory::Base
  output :data, type: Hash

  make :count

  private

  def count
    outputs.data = { total: Post.count }
  end
end
```

A lambda that returns the result of this service, and a lambda that returns a hash:

```ruby
delegate_to -> { Posts::CountService.call! }
```

```ruby
delegate_to -> { { total: Post.count } }
```

A service of Servactory without the output `data` works too: its outputs are read as attributes.

Two things follow from the rule.

**`data` of a model is its attribute, not a wrapper.** A model is read as a whole. For a table `reports` with the columns `title` and `data`:

```ruby
response 200 do
  string :title
  object :data, type: Hash
end

delegate_to -> { Report.first }
# => { "title": "Sales", "data": { "total": 5 } }
```

[`type: Hash`](./attributes.md#any-hash) lets any hash through. A model here is an object whose class has the method `attribute_names`, as with `ActiveRecord` and `ActiveModel::Attributes`.

**Your own `Struct` or `Data` with a field `data` is a wrapper.** Only the contents of the field are read:

```ruby
Snapshot = Struct.new(:id, :data)

response 200 do
  integer :id
  object :data, type: Hash
end

delegate_to -> { Snapshot.new(1, { "total" => 5 }) }
# => { "id": null, "data": null }
```

Return a hash, and the client gets both fields:

```ruby
delegate_to -> { Snapshot.new(1, { "total" => 5 }).to_h }
# => { "id": 1, "data": { "total": 5 } }
```

This concerns only the result itself. Inside of it, as in `{ snapshot: Snapshot.new(…) }`, `data` is an ordinary field.

If the service returns `nil`, an array or a string, the answer is 500: `Service must return a Hash or an object with fields, got NilClass`.

A hash without a declared key gives the client `null`, but an object without a declared field is an error, since the name is most likely misspelled. [Attributes](./attributes.md#models-and-other-objects) describes how Treaty reads models and other objects.

## `treaty` in a controller

`treaty :create` defines the action `create`. A route is still needed.

By default the contract is found [by name](#files-and-class-names). A controller that inherits the action looks for its own contract first, then for the contract of the parent:

```ruby
class PostsController < ApplicationController
  treaty :create
end

class Admin::PostsController < PostsController
end
```

`Admin::PostsController` uses `Admin::Posts::CreateTreaty` if there is one, otherwise `Posts::CreateTreaty`. If it calls `treaty :create` itself, only `Admin::Posts::CreateTreaty` will do.

The second argument names the contract. The controllers that inherit the action use it too:

```ruby
treaty :create, Contracts::NewPost
```

To change the rule for all actions of a controller, override `treaty_class_name`, or `treaty_class` if you have the class itself. An action with a second argument does not ask them:

```ruby
class PostsController < ApplicationController
  treaty :create

  private

  def treaty_class_name
    "Contracts::Posts::#{action_name.camelize}"
  end
end
```

If there is no such class, the answer is 500, and the log shows all names that were tried: `Treaty class not found. Tried: Admin::Posts::CreateTreaty, Posts::CreateTreaty`.

## `provide`

A service does not see the controller. The block of `treaty` lists what the service may ask for:

```ruby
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
```

| Source | Value |
|---|---|
| No `from:` | The method of the controller with this name |
| A symbol | The method of the controller, which may be private |
| A lambda | What it returns. It runs in the controller, so `request` and `current_user` work in it |
| Anything else except `nil` | The value itself |

In the service every name is a method: `inventory.posts`. A source runs when the service reads its value for the first time, and the value is kept until the end of the request. If the service never reads `posts`, `published_posts` is not called. `inventory.to_h` reads everything and returns a hash.

The block itself does not see the controller. `provide :posts, from: published_posts` and `provide :posts if admin?` are errors: name the method with a symbol, and put the condition in the method or in a lambda.

The block runs on every request, so a mistake in it shows on the first one, as a 500 with `Treaty::Exceptions::Definition`:

- a name is provided twice
- a name belongs to a method that `inventory` itself has, such as `:method` or `:to_h`: the service would call that method instead of reading your value
- a name is not a symbol
- the source is `nil`: write `-> {}` if you need it

A misspelled key, such as `form:`, raises `ArgumentError`. If the service asks for a name that is not provided, the answer is 500, and the log lists the names there are. If a source fails, the answer is the same as when the service fails, but the message in the log begins with the source: `Inventory item 'posts' raised KeyError`.

## Calling a contract yourself

`call!` does steps 2 to 5 of [the path of a request](#the-path-of-a-request) without a controller. Use it in tests, in the console and in jobs:

```ruby
result = Events::CreateTreaty.call!(version: "1", params: { title: "Meetup", starts_on: "2026-03-01" })

result.data    # => { id: 1, title: "Meetup", starts_on: Date.new(2026, 3, 1) }
result.status  # => 201
result.version # => a Gem::Version, here equal to Gem::Version.new("1")
```

| Argument | Value |
|---|---|
| `version:` | A string or a number. `nil` means the default version. Required |
| `params:` | A hash with strings or symbols for keys, or `params` of a controller. Required |
| `inventory:` | What `provide` gives in a controller, see below |
| `context:` | The object whose methods `provide` names, usually a controller |

`Result` has three methods:

- `data` - a hash with the attributes from `response`, `{}` if it declares none
- `status` - the status as it is written in the contract: `201` or `:created`
- `version` - the version that answered, also if you passed `nil`. It can be compared: `result.version < Gem::Version.new("2")`

`inspect` of a result includes the data, so a log with the result has everything the client gets.

A rejected request and a failed service raise the same exceptions as in a controller, see [Errors](./errors.md#answer-the-client).

The data for `inventory:` is built with the same `provide`:

```ruby
factory = Treaty::Action::Inventory::Factory.new(:index)
factory.provide :current_user, from: user

Posts::IndexTreaty.call!(version: "1", params: {}, inventory: factory.collection)
```

[Recipes](./recipes.md) shows a complete test of such a contract.

> [!NOTE]
> A lambda in `computed:`, `if:` or `unless:` gets nested hashes as you passed them, see [What lambdas see](./options.md#what-lambdas-see). With `params: { "post" => { "title" => "Hello" } }` the lambda `->(post:) { post[:title] }` finds nothing, because the key is a string. In a controller `post[:title]` works: its `params` answer to both. Pass nested hashes with symbols for keys, or call `with_indifferent_access` on them.

## `info`

`info` describes a contract as data. For the contract from the beginning of this page:

```ruby
Posts::IndexTreaty.info.versions
# => [
#      {
#        version: "1",
#        segments: [1],
#        default: true,
#        summary: "Posts of the current user",
#        deprecated: false,
#        executor: { executor: Posts::IndexService, method: :call },
#        request: {
#          attributes: {
#            status: {
#              type: :string,
#              options: {
#                required: { is: false, message: nil },
#                inclusion: { in: ["draft", "published"], message: nil }
#              },
#              attributes: {}
#            }
#          }
#        },
#        response: {
#          status: 200,
#          attributes: {
#            posts: {
#              type: :array,
#              options: { required: { is: false, message: nil } },
#              attributes: {
#                id: { type: :integer, options: { required: { is: false, message: nil } }, attributes: {} },
#                title: { type: :string, options: { required: { is: false, message: nil } }, attributes: {} }
#              }
#            }
#          }
#        }
#      }
#    ]
```

Options are in their full form: `in:` is called `inclusion`, and `required` is always there. `default` and `deprecated` are what they are at the moment of the call: if they are lambdas, `info` calls them. The service and the lambdas of attributes are not called.

An entity has `info` too. It returns the attributes in the same form: `Posts::Create::RequestEntity.info.attributes`.

### Build a description of the API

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
```

For `Posts::IndexTreaty` it prints:

```text
Posts::IndexTreaty, version 1: Posts of the current user
  status (string, optional)
```

A tool that looks through all classes can tell contracts and entities by the method `treaty?`: `Posts::IndexTreaty.respond_to?(:treaty?)` is `true`, for other classes it is `false`.

### Check the structure in a test

```ruby
RSpec.describe Posts::IndexTreaty do
  it "keeps the attributes that clients of version 1 rely on" do
    version = described_class.info.versions.find { |candidate| candidate[:version] == "1" }

    expect(version.dig(:response, :attributes, :posts, :attributes).keys).to include(:id, :title)
  end
end
```

### Compare two versions

```ruby
first, second = Posts::CreateTreaty.info.versions.map do |version|
  version.dig(:response, :attributes, :post, :attributes).keys
end

second - first # => [:tags]
first - second # => []
```
