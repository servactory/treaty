# Options

An option checks the value of an [attribute](./attributes.md), changes it or decides whether the attribute takes part at all. All options work in a request, in a response and in an entity, on every level.

| Option | What it does | `nil` | An empty string |
|---|---|---|---|
| [`required`](#required) | The attribute must be filled | Rejected | Rejected |
| [`type`](#type) | A message about the type, or the class of an object | Not checked | Accepted only by a `string` |
| [`in`, `inclusion`](#in) | The value must be one of a list | Not checked | Checked like any other value |
| [`format`](#format) | A string must be an email, a UUID, a date and so on | Not checked | Not checked |
| [`transform`](#transform) | A lambda changes the value | Not called | Called |
| [`cast`](#cast) | Converts to another type | Stays `nil` | Becomes `nil`, unless the target is `string` |
| [`computed`](#computed) | A lambda builds the value from other data | What was sent does not matter | What was sent does not matter |
| [`default`](#default) | The value if none was sent | Replaced | Stays, but see `cast` |
| [`as`](#as) | Another name on the other side of the contract | | |
| [`if`, `unless`](#if-and-unless) | The attribute takes part only on a condition | | |

The last two columns are about an optional attribute. A required one rejects both, unless `default:` or `computed:` gives it a value.

An option with a wrong value or a misspelled name raises `Treaty::Exceptions::Definition` when the contract is loaded: `Unknown options for attribute 'title': requred. Known options: type, required, inclusion, format, transform, cast, computed, default, as, if, unless`.

In the examples a comment under `request` shows what the client sends and what the service receives, or the status and the message of the error. Under `response` it shows what the service returns and what the client gets. The message of a 500 is in the log, the client does not see it.

## Which option to choose

| You need | Option |
|---|---|
| Another type: `"2026-03-01"` to a `Date`, a time to a string, `"true"` to `true` | `cast:` |
| The same value in another form: without spaces, in lower case, parsed from JSON | `transform:` |
| A value made of other attributes, or one that nobody sends | `computed:` |
| A value for those who sent none | `default:` |
| A check that no option has: a length, a range, a format of your own | `transform:`, see [A check of your own](#a-check-of-your-own) |

`cast:` knows the types and needs no code. `transform:` sees only its own value and is not called for `nil`. `computed:` sees all the data and always runs. An attribute can have one `transform:`, so several changes are written in one lambda:

```ruby
request do
  string :email, transform: ->(value:) { value.strip.downcase }
end

# { "email": " Ann@Example.com " } => { email: "ann@example.com" }
```

## Order

The order in which you write the options does not matter. They are applied like this:

1. `if:` and `unless:` decide whether the attribute takes part
2. The value is checked as it came: its type, `required:`, `in:`, `format:`, and whether `cast:` can convert it
3. When everything in the request or in the answer is checked, the result is built: `computed:`, `transform:`, `cast:`, `default:`, `as:`

Three things follow from this:

- The checks do not see what `transform:` and `cast:` do. `string :status, in: %w[draft], transform: ->(value:) { value.strip }` rejects `" draft "`
- The lambdas run after the attributes without a condition have been checked, those of `if:` and `unless:` too. [What lambdas see](#what-lambdas-see) says which values a lambda can rely on
- With `transform:` and `cast:` together, `cast:` gets what the lambda returned, and only then it is known whether it can be converted

```ruby
request do
  string :starts_on, cast: :date, transform: ->(value:) { value.strip }
end

# { "starts_on": " 2026-03-01 " } => { starts_on: Date.new(2026, 3, 1) }
# { "starts_on": "soon" } => 422: Cast failed for attribute 'starts_on' from 'string' to 'date'
```

The first mistake ends the check, and the client gets its message only.

## `required`

The attribute must be filled: not `nil`, not `""`, not `[]` and not `{}`. `" "`, `0` and `false` are values.

```ruby
request do
  string :title, :required
  string :summary, :optional
end

# { "title": "Hello" } => { title: "Hello" }
# { "title": "" } => 422: Attribute 'title' is required but was not provided or is empty
```

`:required` is short for `required: true`, `:optional` for `required: false`. The full form is needed for a message of your own:

```ruby
request do
  string :title, required: { is: true, message: "Enter a title" }
end

# {} => 422: Enter a title
```

[Attributes](./attributes.md#required-and-optional) says which attributes are required without this option.

## `type`

Every attribute checks its type without this option: `integer :age` accepts only an `Integer`. It is written for two reasons. The first one is a message of your own:

```ruby
request do
  integer :age, type: { message: "Enter your age as a number" }
end

# { "age": 30 } => { age: 30 }
# { "age": "30" } => 422: Enter your age as a number
```

The second one is the class of an `object`. `type: Hash` accepts [any hash](./attributes.md#any-hash) if there is no block. In a response a class of your own accepts only its objects, see [The class of an object](./attributes.md#the-class-of-an-object):

```ruby
response 200 do
  object :author, type: { is: User, message: "The author must be a User" } do
    string :name
  end
end

# { author: User.first } => { "author": { "name": "Ann" } }
# { author: Post.first } => 500: Posts::ShowTreaty, version 1, response: The author must be a User
```

Other attributes take no class. `string :age, type: Integer` is an error of the contract: `Option 'type' for attribute 'age' contradicts its declared type 'string'. Got: Integer`. To convert the value, use [`cast:`](#cast).

## `in`

The value must be in the list. `inclusion:` is the full name of the same option, and one attribute takes only one of them.

```ruby
request do
  string :status, in: %w[draft published]
end

# { "status": "draft" } => { status: "draft" }
# { "status": "archived" } => 422: Attribute 'status' must be one of: draft, published. Got: 'archived'
```

An empty string is a value like any other, also for an optional attribute. `GET /posts?status=` is rejected, unless `""` is in the list:

```ruby
request do
  string :status, :optional, in: %w[draft published]
end

# {} => {}
# { "status": "" } => 422: Attribute 'status' must be one of: draft, published. Got: ''
```

The list has the type that is sent, not the one after `cast:`:

```ruby
request do
  string :limit, :optional, cast: :integer, in: %w[12 24 48], default: 12
end

# { "limit": "24" } => { limit: 24 }
# { "limit": "" } => { limit: 12 }
# { "limit": "100" } => 422: Attribute 'limit' must be one of: 12, 24, 48. Got: '100'
```

The list is an array. Turn a range into one: `integer :age, in: (18..100).to_a`. With `in: 18..100` the contract is not loaded: `Option 'inclusion' for attribute 'age' must have a non-empty array of allowed values`.

A list with a message is written as `in: { in: %w[draft published], message: "Choose a status" }`.

## `format`

A `string` must be written in one of these formats:

| Format | Accepts |
|---|---|
| `:uuid` | `550e8400-e29b-41d4-a716-446655440000`, any version, in upper or lower case |
| `:email` | An address that an HTML form accepts, `ann@localhost` too |
| `:password` | 8 to 16 characters, among them a digit, a lowercase and an uppercase Latin letter |
| `:date` | `2026-03-01`, a time after it is allowed |
| `:datetime` | `2026-03-01T10:30:00Z`, `2026-03-01 10:30:00`, `2026-03-01 10:30:00 +0300`, `2026-03-01` |
| `:time` | `10:30`, `10:30:00`, `10:30 AM`, and everything that `:datetime` accepts |
| `:duration` | `PT1H30M`, `P1D`, but not `1 hour` |
| `:boolean` | `true`, `false`, `1`, `0`, in upper or lower case |

```ruby
request do
  string :email, format: :email
end

# { "email": "ann@example.com" } => { email: "ann@example.com" }
# { "email": "ann" } => 422: Attribute 'email' has invalid email format
```

For any other format write [a check of your own](#a-check-of-your-own): `format: /…/` is an error of the contract, `Unknown format`.

The usual message does not say what the format is. For a password it is worth a message of your own:

```ruby
request do
  string :password, format: { is: :password, message: "Use 8 to 16 characters with a digit, a lowercase and an uppercase letter" }
end

# { "password": "Secret123" } => { password: "Secret123" }
# { "password": "secret" } => 422: Use 8 to 16 characters with a digit, a lowercase and an uppercase letter
```

The value stays a string. For dates and booleans `cast:` checks the string itself, so `format:` is not needed next to it. A duration is converted with a lambda:

```ruby
request do
  string :length, format: :duration, transform: ->(value:) { ActiveSupport::Duration.parse(value) }
end

# { "length": "PT1H30M" } => { length: 90.minutes }
# { "length": "1 hour" } => 422: Attribute 'length' has invalid duration format
```

With another type than `string` the contract is not loaded: `Option 'format' for attribute 'id' can only be used with String type. Current type: integer`.

## `transform`

The lambda gets the value and returns the one to use instead. The argument is called `value:`.

```ruby
request do
  string :title, transform: ->(value:) { value.strip }
  string :settings, :optional, transform: { is: ->(value:) { JSON.parse(value) }, message: "Send settings as JSON" }
end

# { "title": " Hello ", "settings": "{\"color\":\"red\"}" } => { title: "Hello", settings: { "color" => "red" } }
# { "title": "Hello", "settings": "red" } => 422: Send settings as JSON
```

The result is not checked and may be of another type. A string of spaces is a value, so it passes `required:`, and the lambda makes it empty. To get the default instead, return `nil`:

```ruby
request do
  string :title, transform: ->(value:) { value.strip.presence }, default: "Untitled"
end

# { "title": "   " } => { title: "Untitled" }
```

On an `object` or an `array` the lambda gets the value after the attributes inside have been processed:

```ruby
request do
  array :tags, transform: ->(value:) { value.uniq } do
    string :_self, transform: ->(value:) { value.downcase }
  end
end

# { "tags": ["Ruby", "ruby"] } => { tags: ["ruby"] }
```

If the lambda fails in a request, the value of the client does not suit it, and the answer is 422: `Transform failed for attribute 'settings'`. An exception with a status of its own [keeps it](#if-a-lambda-fails).

### A check of your own

No option checks a length, a range or a format of your own. Write such a check in `transform:` with a `message:`. The lambda returns the value if it is right and raises an exception if it is not:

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
  integer :age, :optional, transform: {
    is: ->(value:) { value.between?(18, 100) ? value : raise(ArgumentError, "out of range") },
    message: "The age must be from 18 to 100"
  }
end

# { "title": "Hello", "code": "ABC-1234", "age": 30 } => { title: "Hello", code: "ABC-1234", age: 30 }
# { "title": "Hello, world" } => 422: The title can have up to 10 characters
# { "title": "Hello", "code": "abc" } => 422: Send the code as ABC-1234
# { "title": "Hello", "age": 17 } => 422: The age must be from 18 to 100
# { "title": "Hello", "age": null } => { title: "Hello", age: nil }
```

- For `nil` the lambda is not called, so a value that must be there is a matter of `required:`
- The lambda runs before `cast:`, so it gets the value in the type that was sent
- The text of the exception goes [to the log](./errors.md#values-in-the-log) with every refusal, so do not put the value in it

A check that needs a database or several attributes belongs in the service, which can [refuse](./errors.md#refuse-from-your-own-code) as well.

## `cast`

Converts the value to another type. The attribute has the type that comes in, and `cast:` names the one that goes out:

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
  date :starts_on, cast: :string
  time :created_at, cast: :integer
end

# { id: 7, starts_on: Date.new(2026, 3, 1), created_at: Time.utc(2026, 1, 15, 10, 30) } => { "id": "7", "starts_on": "2026-03-01", "created_at": 1768473000 }
# { id: 7 } => { "id": "7", "starts_on": null, "created_at": null }
```

The conversions:

| From | `integer` | `string` | `boolean` | `date` | `time` | `datetime` |
|---|---|---|---|---|---|---|
| `integer` | The same | `"7"` | `0` is `false`, the rest `true` | The day of a Unix time | A Unix time | A Unix time |
| `string` | `"42"`, `"-7"`, `"010"` is `10` | The same | See below | See below | See below | See below |
| `boolean` | `1`, `0` | `"true"`, `"false"` | The same | No | No | No |
| `date` | Unix time of midnight | `"2026-03-01"` | No | The same | Midnight | Midnight |
| `time` | Unix time | `"2026-03-01T10:30:00Z"` | No | Its day | The same | The same moment |
| `datetime` | Unix time | `"2026-03-01T10:30:00+00:00"` | No | Its day | The same moment | The same |

What a string may be:

- For `boolean`: `true`, `1`, `yes`, `on` and `false`, `0`, `no`, `off`, in upper or lower case
- For `integer`: a sign and digits. `"4.2"` and `"1_000"` are rejected
- For `date` and `datetime`: ISO 8601, `2026-03-01` or `2026-03-01T10:30:00+03:00`. A space is allowed in place of `T` and before an offset in digits, and ` UTC` in place of `Z`, so the result of `Time#to_s` is accepted too: `2026-03-01 10:30:00 +0300` or `2026-03-01 10:30:00 UTC`
- For `time`: the same, and also `10:30` or `10:30 AM`, which is today

Spaces around a number or a boolean are ignored, around a date they are an error. Dates in other forms, such as `01.03.2026` or `Mar 1, 2026`, are rejected, and so is a day that does not exist, `2026-02-30`. A time with an offset keeps it. A time without one, a date and a number are read in `Time.zone`.

A conversion marked "No" is an error of the contract: `Option 'cast' for attribute 'paid' does not support conversion from 'boolean' to 'date'`. So is `cast:` on an `object` or an `array`; write a `transform:` there.

## `computed`

The lambda builds the value from other data. Name the attributes of the root that it needs:

```ruby
request do
  object :user do
    string :first_name
    string :last_name
    string :full_name, computed: ->(user:) { "#{user[:first_name]} #{user[:last_name]}" }
  end
end

# { "user": { "first_name": "Ann", "last_name": "Lee" } } => { user: { first_name: "Ann", last_name: "Lee", full_name: "Ann Lee" } }
# { "user": { "first_name": "Ann" } } => 422: Attribute 'user.last_name' is required but was not provided or is empty
```

The client does not have to send the attribute, and it does not need `:optional`. If the client sends it anyway, the value is not checked, and the lambda replaces it.

The result may be of any type. It goes through the block, `transform:` and `cast:` of the attribute, if there are any. If the lambda returns `nil`, `default:` is used.

A [failure](#if-a-lambda-fails) is a 500, since the client did not send this value and cannot correct it. The log says `Computed failed for attribute 'total'` and names the exception. A result that the block, `transform:` or `cast:` does not accept is a 500 too. If it is the data of the client that breaks the lambda, give the option a message, and in a request the answer is 422 with it:

```ruby
request do
  integer :amount
  integer :people
  integer :share, computed: { is: ->(amount:, people:) { amount / people }, message: "There must be at least one person" }
end

# { "amount": 90, "people": 3 } => { amount: 90, people: 3, share: 30 }
# { "amount": 90, "people": 0 } => 422: There must be at least one person
```

[What lambdas see](#what-lambdas-see) describes the arguments.

## `default`

The value for an attribute that was not sent or is `nil`. `""`, `[]`, `{}` and `false` are not replaced: an optional attribute keeps them, and a required one rejects the first three as empty.

```ruby
request do
  integer :page, default: 1
  array :tags, :optional, default: [] do
    string :_self
  end
end

# {} => { page: 1, tags: [] }
# { "page": null } => { page: 1, tags: [] }
# { "page": 2, "tags": ["ruby"] } => { page: 2, tags: ["ruby"] }
# { "page": "2" } => 422: Attribute 'page' must be an Integer, got String
```

Every request gets its own copy of a string, an array or a hash, so the service can change it.

A constant is computed once, when the contract is loaded. With `default: Time.current` all requests would get the time when the application started. A value that changes is written as a lambda, which runs on every request:

```ruby
request do
  string :starts_at, cast: :time, default: -> { Time.current }
end
```

The default does not go through `transform:` and `cast:`, so write it in the type they give. A constant is checked against the type, `in:` and `format:` when the contract is loaded:

```ruby
request do
  string :page, cast: :integer, default: "1"
end

# Treaty::Exceptions::Definition: Option 'default' for attribute 'page' must be a value of type 'integer', the target of 'cast'. Got: String
```

What a lambda returns is not checked. If the lambda [fails](#if-a-lambda-fails), the answer is 500.

A hash is the default itself, `default: { color: "red" }`, unless its key is `is:`, as in the [full form](#your-own-messages) of an option.

Defaults inside of an object work only if the object is there. To fill them in when the client sends nothing, give the object a default too:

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

The name of the attribute on the other side: the one the service receives, or the one the client gets.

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

The lambdas and the messages use the name from the contract, not the one from `as:`.

Two attributes can get the same name only if each of them has `if:` or `unless:` and no request meets both conditions. Without a condition the contract is not loaded:

```ruby
request do
  string :login, as: :email
  string :email
end

# Treaty::Exceptions::Definition: Attributes 'login' and 'email' have the same result name 'email'. Two attributes can share a name only if each has 'if' or 'unless'
```

## `if` and `unless`

With `if:` the attribute takes part if the lambda returns a true value, with `unless:` if it returns `false` or `nil`. An attribute that does not take part is not checked, and there is no such key in the result, not even with `null`.

```ruby
request do
  object :post do
    string :status, :optional
    string :published_at, cast: :datetime, if: ->(post:) { post[:status]&.downcase == "published" }
  end
end

# { "post": { "status": "Published", "published_at": "2026-03-01" } } => { post: { status: "Published", published_at: DateTime.new(2026, 3, 1) } }
# { "post": { "status": "draft", "published_at": "soon" } } => { post: { status: "draft" } }
# { "post": { "status": "published" } } => 422: Attribute 'post.published_at' is required but was not provided or is empty
```

The optional `status` may be missing, hence `&.`. A lambda that [fails](#if-a-lambda-fails) is a 500. The log says `Conditional evaluation failed for attribute 'post.published_at'` and names the exception.

In a response:

```ruby
response 200 do
  object :product do
    string :name

    object :rating, unless: ->(product:) { product[:votes].zero? } do
      integer :stars
    end
  end
end

# { product: { name: "Lamp", votes: 3, rating: { stars: 5 } } } => { "product": { "name": "Lamp", "rating": { "stars": 5 } } }
# { product: { name: "Lamp", votes: 0 } } => { "product": { "name": "Lamp" } }
```

`votes` is not declared: the lambda sees it, and the client does not get it.

An attribute has either `if:` or `unless:`. Write two conditions in one lambda. Both options together are an error of the contract: `Attribute 'rating' cannot have both 'if' and 'unless' options. Use only one conditional option.`

If several attributes share a condition, put them in a [group](./attributes.md#a-group-of-attributes-object-_self).

## What lambdas see

| Option | Arguments |
|---|---|
| `transform` | `value:` |
| `computed` | The attributes of the root |
| `if`, `unless` | The attributes of the root and every object around the attribute. In an array the name of the array gives the element |
| `default` | None |
| `message` | See [Your own messages](#your-own-messages) |

A lambda names what it needs: `->(post:)`, `->(user:, post:)`, or `->(**attributes)` for everything there is.

`computed:`, `if:` and `unless:` get the data as they came from the client or from the service, before `transform:`, `cast:` and `default:`. An attribute declared without `if:`, `unless:` and `computed:` has been checked by then: it has its declared type or is `nil`. The rest may be anything that was sent, and the lambda has to check it itself:

- an attribute that is not declared
- an attribute with `if:` or `unless:`, and everything inside an object or a group with them. If the condition is not met, nobody checks the value. A lambda of another `if:` or `unless:` may also run before the check
- what was sent for an attribute with `computed:`, and everything inside it

```ruby
request do
  string :title, transform: ->(value:) { value.strip }
  string :source, computed: ->(title:, campaign:) { "#{campaign}: #{title.inspect}" }
end

# { "title": " Hello ", "campaign": "spring" } => { title: "Hello", source: "spring: \" Hello \"" }
```

If an attribute was not sent, a declared one is `nil`. An undeclared one is an error of Ruby, `missing keyword: :campaign`, and the answer is 500. An argument with a value of its own, `->(title:, campaign: nil)`, prevents that.

If the service returned a model inside of a hash, the lambda gets the model itself with all its methods:

```ruby
response 200 do
  object :post do
    string :title
    boolean :by_ann, computed: ->(post:) { post.author.name == "Ann" }
  end
end

# { post: Post.first } => { "post": { "title": "Hello", "by_ann": true } }
```

If the whole answer is a model, there is no name for it, and the lambda gets its declared attributes: `->(title:)`.

In an array `if:` and `unless:` see one element under the name of the array, and `computed:` sees the whole array:

```ruby
request do
  array :rows do
    string :kind
    string :url, if: ->(rows:) { rows[:kind] == "link" }
    integer :total, computed: ->(rows:) { rows.size }
  end
end

# { "rows": [{ "kind": "link", "url": "/a" }, { "kind": "text" }] } => { rows: [{ kind: "link", url: "/a", total: 2 }, { kind: "text", total: 2 }] }
```

Name the array here, as in `->(rows:)`: for `->(**attributes)` everything in the root is copied for every element, which is noticeable on a long list.

If you call the contract without a controller, the keys of nested hashes are what you passed, see [Calling a contract yourself](./contracts.md#calling-a-contract-yourself).

### If a lambda fails

A bug in a lambda is a 500, except for `transform:` in a request, where it is a 422. But a lambda in a request can also refuse on purpose:

- An exception that has a status in Rails keeps it. With `transform: ->(value:) { User.find(value) }` an unknown `id` is a 404, and it is the same in `computed:`, `default:`, `if:` and `unless:`
- `raise Treaty::Exceptions::Failure, "Choose another day"` is a 422 with this text

A message of your own in `transform:` or `computed:` comes before the first rule: the answer is 422 with it. In a response every failure is a 500. [Errors](./errors.md#when-a-lambda-fails) has the whole table.

## Your own messages

The full form of an option is a hash of its value and `message:`. The value is under `is:`, for `in:` under `in:` and for `cast:` under `to:`:

```ruby
request do
  string :title, required: { is: true, message: "Enter a title" }
  string :status, in: { in: %w[draft published], message: "Choose a status" }
  string :starts_on, cast: { to: :date, message: "Enter a date, such as 2026-03-01" }
end

# { "title": "Hello", "status": "draft", "starts_on": "2026-03-01" } => { title: "Hello", status: "draft", starts_on: Date.new(2026, 3, 1) }
# { "title": "Hello", "status": "draft", "starts_on": "soon" } => 422: Enter a date, such as 2026-03-01
```

A message belongs to one option. An attribute with `required:` and `in:` can have two.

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

`error` is the text of the original exception. It is written for a developer, so do not show it to the client as it is.

Inside of an array the message gets its place in front:

```ruby
request do
  array :rows do
    string :title, required: { is: true, message: "Enter a title" }
  end
end

# { "rows": [{ "title": "First" }, {}] } => 422: Error in array 'rows' at index 1: Enter a title
```

If the lambda returns `nil` or fails, the usual text is used. In a response your message goes to the log, not to the client. `default`, `as`, `if` and `unless` do not use a message.

To change a text everywhere or to translate it, use the locale files, see [Errors](./errors.md#translate-the-messages).
