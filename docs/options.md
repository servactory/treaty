# Options

[← Back to Documentation](./README.md)

An option checks the value of an [attribute](./attributes.md), changes it or decides whether the attribute is used. Options work in requests, responses and entities.

`:_self` [in an array](./attributes.md#arrays) takes all of them except `as`, `if` and `unless`, and a [group](./attributes.md#object-_self) only `required`, `if` and `unless`.

## All Options

The last two columns are about optional attributes. A required one rejects both values, but accepts `nil` with `default:` and anything with `computed:`.

| Option | What it does | `nil` | `""` |
|---|---|---|---|
| [`required`](#required) | The attribute must be filled | Rejected | Rejected |
| [`type`](#type) | Sets a message about the type, or the class of an object | Not checked | Accepted only by a `string` |
| [`in`, `inclusion`](#in) | The value must be in a list | Not checked | Checked |
| [`format`](#format) | A string must be an email, a UUID and so on | Not checked | Not checked |
| [`transform`](#transform) | A lambda changes the value | Not called | Called |
| [`cast`](#cast) | Converts to another type | Stays `nil` | Becomes `nil`, except with `cast: :string` |
| [`computed`](#computed) | A lambda builds the value from other data | Replaced | Replaced |
| [`default`](#default) | The value if none was sent | Replaced | Stays, unless `cast:` makes it `nil` |
| [`as`](#as) | Another name on the other side | | |
| [`if`, `unless`](#if-and-unless) | The attribute is used on a condition | | |

## Which Option to Choose

| You need | Option |
|---|---|
| Another type: a `Date` from `"2026-03-01"` | `cast:` |
| Another form of the same value: without spaces, in lower case | `transform:` |
| A value made of other attributes | `computed:` |
| A value for those who sent none | `default:` |
| A check that no option has: a length, a range of dates or fractional numbers | `transform:`, see [A Check of Your Own](#a-check-of-your-own) |

## Order

The order in which you write options does not matter. They are applied like this:

1. `if:` and `unless:` decide whether the attribute is used.
2. The value is checked as it was sent: its type, `required:`, `in:`, `format:`.
3. The result is built: `computed:`, `transform:`, `cast:`, `default:`, `as:`.

So `in:` does not see what `transform:` does:

```ruby
request do
  string :status, in: %w[draft published], transform: ->(value:) { value.strip }
end

# { "status": "draft" } => { status: "draft" }
# { "status": " draft " } => 422: Attribute 'status' must be one of: draft, published. Got: ' draft '
```

The first mistake ends the request, and the client gets only its message.

## `required`

The attribute must be [filled](./attributes.md#missing-and-empty-values). `:required` is short for `required: true`, `:optional` for `required: false`:

```ruby
request do
  string :title, :required
  string :summary, :optional
end

# { "title": "Hello" } => { title: "Hello" }
# { "title": "" } => 422: Attribute 'title' is required but was not provided or is empty
```

Without this option it depends on [where the attribute is declared](./attributes.md#required-and-optional).

## `type`

The type is checked without this option. Write it for a message of your own:

```ruby
request do
  integer :age, type: { message: "Enter your age as a number" }
end

# { "age": 30 } => { age: 30 }
# { "age": "30" } => 422: Enter your age as a number
```

For an `object` it can also be [`Hash`](./attributes.md#any-hash) or, in a response, a [class of your own](./attributes.md#the-class-of-an-object):

```ruby
response 200 do
  object :author, type: { is: User, message: "The author must be a User" } do
    string :name
  end
end

# { author: User.first } => { "author": { "name": "Ann" } }
# { author: Post.first } => 500: Posts::ShowTreaty, version 1, response: The author must be a User
```

## `in`

The value must be in the list. `inclusion:` is the full name of the option:

```ruby
request do
  string :status, :optional, in: %w[draft published]
end

# { "status": "draft" } => { status: "draft" }
# { "status": "archived" } => 422: Attribute 'status' must be one of: draft, published. Got: 'archived'
# { "status": "" } => 422: Attribute 'status' must be one of: draft, published. Got: ''
```

To accept `""` in an optional attribute, add it to the list. Turn a range of integers into an array: `in: (18..100).to_a`.

With `cast:` the list has the values that are sent:

```ruby
request do
  string :limit, :optional, cast: :integer, in: %w[12 24 48], default: 12
end

# { "limit": "24" } => { limit: 24 }
# { "limit": "" } => { limit: 12 }
# { "limit": "100" } => 422: Attribute 'limit' must be one of: 12, 24, 48. Got: '100'
```

## `format`

A `string` must have one of these formats:

| Format | Accepts |
|---|---|
| `:uuid` | `550e8400-e29b-41d4-a716-446655440000`, any version, in any case |
| `:email` | What an HTML form accepts, `ann@localhost` too |
| `:password` | 8 to 16 characters with a digit, a lowercase and an uppercase Latin letter |
| `:date` | `2026-03-01`, also with a time after it |
| `:datetime` | `2026-03-01T10:30:00Z`, `2026-03-01 10:30:00`, `2026-03-01 10:30:00 +0300`, `2026-03-01` |
| `:time` | `10:30`, `10:30:00`, `10:30 AM`, and what `:datetime` accepts |
| `:duration` | `PT1H30M`, `P1D` |
| `:boolean` | `true`, `false`, `1`, `0`, in any case |

```ruby
request do
  string :email, format: :email
end

# { "email": "ann@example.com" } => { email: "ann@example.com" }
# { "email": "ann" } => 422: Attribute 'email' has invalid email format
```

The usual message does not explain the format. For a password write your own:

```ruby
request do
  string :password, format: { is: :password, message: "Use 8 to 16 characters with a digit, a lowercase and an uppercase letter" }
end

# { "password": "Secret123" } => { password: "Secret123" }
# { "password": "secret" } => 422: Use 8 to 16 characters with a digit, a lowercase and an uppercase letter
```

The value stays a string. To get a date or a boolean, write `cast:` alone: it checks the string itself.

## `transform`

A lambda gets the value and returns the one to use instead:

```ruby
request do
  string :email, transform: ->(value:) { value.strip.downcase }
  string :settings, :optional, transform: ->(value:) { JSON.parse(value) }
end

# { "email": " Ann@Example.com ", "settings": "{\"color\":\"red\"}" }
# => { email: "ann@example.com", settings: { "color" => "red" } }
# { "email": "ann@example.com", "settings": "red" } => 422: Transform failed for attribute 'settings'
```

The result is not checked and can have any type. On an `object` or an `array` the lambda runs after those of the attributes inside.

A string of spaces counts as filled. To replace it with the default, return `nil`:

```ruby
request do
  string :title, transform: ->(value:) { value.strip.presence }, default: "Untitled"
end

# { "title": "   " } => { title: "Untitled" }
```

### A Check of Your Own

No option checks a length, a range of dates or fractional numbers, or a format of your own. Raise an exception in `transform:` and add a `message:`:

```ruby
request do
  string :title, transform: {
    is: ->(value:) { value.length <= 10 ? value : raise(ArgumentError, "too long") },
    message: "The title can have up to 10 characters"
  }
  string :code, :optional, transform: {
    is: ->(value:) { value.match?(/\A[A-Z]{3}-\d{4}\z/) ? value : raise(ArgumentError, "wrong format") },
    message: "Send the code as ABC-1234"
  }
end

# { "title": "Hello", "code": "ABC-1234" } => { title: "Hello", code: "ABC-1234" }
# { "title": "Hello, world" } => 422: The title can have up to 10 characters
# { "title": "Hello", "code": "abc" } => 422: Send the code as ABC-1234
```

The text of the exception goes [to the log](./errors.md#values-in-the-log), so do not put the value in it.

If a check needs the database or several attributes, let the service [refuse](./errors.md#refuse-from-your-own-code).

## `cast`

Declare the type that is sent. `cast:` names the type you get:

```ruby
request do
  string :starts_on, cast: :date
  string :notify, :optional, cast: :boolean
end

# { "starts_on": "2026-03-01", "notify": "yes" } => { starts_on: Date.new(2026, 3, 1), notify: true }
# { "starts_on": "2026-03-01", "notify": "" } => { starts_on: Date.new(2026, 3, 1), notify: nil }
# { "starts_on": "01.03.2026" } => 422: Cast failed for attribute 'starts_on' from 'string' to 'date'
```

```ruby
response 200 do
  integer :id, cast: :string
  time :created_at, cast: :integer
end

# { id: 7, created_at: Time.utc(2026, 1, 15, 10, 30) } => { "id": "7", "created_at": 1768473000 }
```

Strings are in the second table.

| From | `integer` | `string` | `boolean` | `date` | `time` | `datetime` |
|---|---|---|---|---|---|---|
| `integer` | The same | `"7"` | `0` is `false`, the rest `true` | The day of a Unix time | A Unix time | A Unix time |
| `boolean` | `1`, `0` | `"true"`, `"false"` | The same | No | No | No |
| `date` | Unix time of midnight | `"2026-03-01"` | No | The same | Midnight | Midnight |
| `time` | Unix time | `"2026-03-01T10:30:00Z"` | No | Its day | The same | The same moment |
| `datetime` | Unix time | `"2026-03-01T10:30:00+00:00"` | No | Its day | The same moment | The same |

For an `object` or an `array` write a `transform:`.

What a string can be:

| To | Accepts |
|---|---|
| `integer` | `42`, `-7`, but not `4.2` or `1_000` |
| `boolean` | `true`, `1`, `yes`, `on` and `false`, `0`, `no`, `off`, in any case |
| `date`, `datetime` | `2026-03-01`, `2026-03-01T10:30:00+03:00`, `2026-03-01 10:30:00 +0300`, `2026-03-01 10:30:00 UTC` |
| `time` | The same, and `10:30` or `10:30 AM`, which is today |

A time without an offset, a date and a number are read in `Time.zone`.

## `computed`

A lambda builds the value from other attributes. The client does not send it, and if it does, the value is replaced:

```ruby
request do
  object :user do
    string :first_name
    string :last_name
    string :full_name, computed: ->(user:) { "#{user[:first_name]} #{user[:last_name]}" }
  end
end

# { "user": { "first_name": "Ann", "last_name": "Lee" } }
# => { user: { first_name: "Ann", last_name: "Lee", full_name: "Ann Lee" } }
```

The result can have any type, but a block or `cast:` of the attribute must accept it. [What Lambdas See](#what-lambdas-see) describes the arguments.

If the lambda fails, the client gets 500. If the client can cause the failure, add a `message:`, and the status is 422:

```ruby
request do
  integer :amount
  integer :people
  integer :share, computed: { is: ->(amount:, people:) { amount / people }, message: "There must be at least one person" }
end

# { "amount": 90, "people": 3 } => { amount: 90, people: 3, share: 30 }
# { "amount": 90, "people": 0 } => 422: There must be at least one person
```

## `default`

The value for an attribute that was not sent or is `nil`. It does not replace `""`, `[]`, `{}` and `false`:

```ruby
request do
  integer :page, default: 1
  array :tags, :optional, default: ["ruby"] do
    string :_self
  end
end

# {} => { page: 1, tags: ["ruby"] }
# { "page": null, "tags": [] } => { page: 1, tags: [] }
```

A constant is computed once, when the contract is loaded. Write a value that changes as a lambda:

```ruby
request do
  string :starts_at, cast: :time, default: -> { Time.current }
end

# {} => { starts_at: Time.current }
```

The default does not go through `transform:` and `cast:`, so write it in the type they give. When the contract is loaded, a constant is checked against the type, `in:` and `format:`, with `cast:` only against the target type, with `transform:` alone not at all:

```ruby
request do
  string :page, cast: :integer, default: "1"
end

# Treaty::Exceptions::Definition: Option 'default' for attribute 'page' must be a value of type 'integer',
# the target of 'cast'. Got: String
```

Defaults inside an object work only if the object is there. Give it a default too:

```ruby
request do
  object :settings, default: {} do
    string :theme, default: "light"
    string :language, default: "en"
  end
end

# {} => { settings: { theme: "light", language: "en" } }
# { "settings": { "theme": "dark" } } => { settings: { theme: "dark", language: "en" } }
```

## `as`

The name of the attribute for the service in a request, and for the client in a response:

```ruby
request do
  string :firstName, as: :first_name
end

# { "firstName": "Ann" } => { first_name: "Ann" }
# {} => 422: Attribute 'firstName' is required but was not provided or is empty
```

```ruby
response 200 do
  string :first_name, as: :firstName
end

# { first_name: "Ann" } => { "firstName": "Ann" }
```

Lambdas and messages use the name from the contract.

Two attributes can get one name if each has `if:` or `unless:` and their conditions are never met together.

## `if` and `unless`

The attribute is used only if the lambda of `if:` returns a true value, or that of `unless:` a false one. Otherwise it is not checked, and its key is not in the result:

```ruby
request do
  object :post do
    string :status
    string :published_at, cast: :datetime, if: ->(post:) { post[:status] == "published" }
  end
end

# { "post": { "status": "published", "published_at": "2026-03-01" } }
# => { post: { status: "published", published_at: DateTime.new(2026, 3, 1) } }
# { "post": { "status": "draft", "published_at": "soon" } } => { post: { status: "draft" } }
# { "post": { "status": "published" } }
# => 422: Attribute 'post.published_at' is required but was not provided or is empty
```

```ruby
response 200 do
  object :product do
    string :name

    object :rating, unless: ->(product:) { product[:votes].zero? } do
      integer :stars
    end
  end
end

# { product: { name: "Lamp", votes: 3, rating: { stars: 5 } } }
# => { "product": { "name": "Lamp", "rating": { "stars": 5 } } }
# { product: { name: "Lamp", votes: 0 } } => { "product": { "name": "Lamp" } }
```

For several attributes with one condition use a [group](./attributes.md#object-_self).

## What Lambdas See

| Option | Arguments |
|---|---|
| `transform` | `value:` |
| `computed` | The top-level attributes |
| `if`, `unless` | The top-level attributes and every enclosing object under its name: `->(author:)` inside `object :author` |
| `default` | None |
| `message` | See [Your Own Messages](#your-own-messages) |

`computed:`, `if:` and `unless:` get the data as it was sent, with undeclared attributes too:

```ruby
request do
  string :title, transform: ->(value:) { value.strip }
  string :source, computed: ->(title:, campaign: nil) { "#{campaign}: #{title.inspect}" }
end

# { "title": " Hello ", "campaign": "spring" } => { title: "Hello", source: "spring: \" Hello \"" }
# { "title": "Hello" } => { title: "Hello", source: ": \"Hello\"" }
```

- A declared attribute that was not sent is `nil`. An undeclared one is an error, unless the argument has a value of its own, such as `campaign: nil`
- Undeclared attributes and those with `if:`, `unless:` or `computed:` may not have been checked, so they can hold anything
- If the service returned a model in a hash, the lambda gets the model. If the whole response is a model, it gets the declared attributes: `->(title:)`

In an array `if:` and `unless:` get one element under the name of the array, and `computed:` gets the whole array:

```ruby
request do
  array :rows do
    string :kind
    string :url, if: ->(rows:) { rows[:kind] == "link" }
    integer :total, computed: ->(rows:) { rows.size }
  end
end

# { "rows": [{ "kind": "link", "url": "/a" }, { "kind": "text" }] }
# => { rows: [{ kind: "link", url: "/a", total: 2 }, { kind: "text", total: 2 }] }
```

`->(**attributes)` takes everything. Avoid it in an array: all top-level attributes are copied for every element.

### If a Lambda Fails

If a `transform:`, or a `computed:` with a `message:`, fails in a request, the client gets 422. After any other failure it gets 500, in a response always. If `message:` fails, the usual text is used.

See [the table for all lambdas](./errors.md#when-a-lambda-fails) and [how a lambda refuses a request](./errors.md#refuse-from-your-own-code).

## Your Own Messages

Write the option as a hash with `message:`. The value is under `is:`, for `in:` under `in:` and for `cast:` under `to:`:

```ruby
request do
  string :title, required: { is: true, message: "Enter a title" }
  string :status, in: { in: %w[draft published], message: "Choose a status" }
  string :starts_on, cast: { to: :date, message: "Enter a date, such as 2026-03-01" }
end

# { "status": "draft", "starts_on": "2026-03-01" } => 422: Enter a title
# { "title": "Hello", "status": "archived", "starts_on": "2026-03-01" } => 422: Choose a status
# { "title": "Hello", "status": "draft", "starts_on": "soon" } => 422: Enter a date, such as 2026-03-01
```

A lambda builds the text from the arguments that it names:

```ruby
request do
  string :status, in: {
    in: %w[draft published],
    message: ->(value:, allowed_values:) { "There is no status #{value}, choose #{allowed_values.join(' or ')}" }
  }
end

# { "status": "archived" } => 422: There is no status archived, choose draft or published
```

| Option | Arguments |
|---|---|
| All of them | `attribute`, the name without the path |
| `required` | `value` |
| `type` | `value`, `expected_type`, `actual_type` |
| `in` | `value`, `allowed_values` |
| `format` | `value`, `format_name` |
| `cast` | `value`, `from`, `to`, `error` |
| `transform`, `computed` | `error` |

`error` is the text of the original exception. Do not show it to the client.

In an array the place comes first: `Error in array 'rows' at index 1: Enter a title`.

To change a text everywhere or to translate it, see [Errors](./errors.md#translate-the-messages).

## See Also

- [Contracts](./contracts.md) - Requests, responses, services and controllers
- [Attributes](./attributes.md) - Types, nested data and entities
- [Versioning](./versioning.md) - Choosing, adding and removing versions
- [Errors](./errors.md) - Exceptions, statuses and translations
- [Recipes](./recipes.md) - Lists, nested data, Servactory and tests

[← Back to Documentation](./README.md)
