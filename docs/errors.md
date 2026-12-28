# Errors

[← Back to Documentation](./README.md)

When something goes wrong, Treaty raises an exception. Its class says who has to fix the problem, its message where it is.

## Three Kinds of Errors

| Exception | Who fixes it | The client gets |
|---|---|---|
| `Treaty::Exceptions::Rejection` | The client | A status such as 422, and a message that is safe to show |
| `Treaty::Exceptions::Definition` | The author of the contract | 500, if the mistake was not found when the contract was loaded |
| `Treaty::Exceptions::Execution` | The author of the service or of a lambda | 500 |

**Do not rescue `Definition` and `Execution`**: their messages can show your data and the paths of your files. Rails responds with 500 and writes the message [to the log](#find-the-cause).

## Answer the Client

One handler in your base controller is enough:

```ruby
# app/controllers/application_controller.rb
class ApplicationController < ActionController::API
  rescue_from Treaty::Exceptions::Rejection do |error|
    render json: { error: { message: error.message } }, status: error.status
  end
end

# {} => 422: { "error": { "message": "Attribute 'title' is required but was not provided or is empty" } }
```

Without a handler the client gets the same status, but not the message.

The subclasses of `Rejection` tell the reasons apart:

| Exception | Status | Reason |
|---|---|---|
| `Validation` | 422 | The data does not match `request` |
| `SpecifiedVersionNotFound` | 400 | The client names no version, and the contract has no [default one](./versioning.md#the-default-version) |
| `VersionNotFound` | 404 | The contract does not have the version that the client names |
| `Deprecated` | 410 | The version is [switched off](./versioning.md#deprecated) |
| `Failure` | 422 | [Your code](#refuse-from-your-own-code) has refused |
| `Rejection` itself | The one from Rails | Your code raised an exception that Rails [maps to a status](#a-status-for-your-own-exception) |

- Declare a handler for `StandardError` above this one, because Rails takes the last match. Such a handler also catches `Execution`, and `Rails.error` does not see it
- `ActiveRecord::RecordNotFound` from a service comes to the handler for `Rejection`, not to its own

### List the Versions with 404

Put a handler for a subclass below the one for `Rejection`:

```ruby
rescue_from Treaty::Exceptions::VersionNotFound do |error|
  versions = treaty_class.info.versions.reject { |version| version[:deprecated] }.map { |version| version[:version] }

  render json: { error: { message: error.message, versions: versions } }, status: error.status
end

# X-Api-Version: 5
# => 404: { "error": { "message": "Version 5 not found in treaty definition", "versions": ["2", "3"] } }
```

`treaty_class` finds the contract by name and ignores the second argument of `treaty`.

## Refuse from Your Own Code

A service, a lambda of a contract, a source of `provide` and `config.version` can refuse a request:

| Raised | The client gets |
|---|---|
| `raise Treaty::Exceptions::Failure, "Already paid"` | `422: Already paid` |
| `fail!(message: "Already paid")` and [any other failure](#failures-of-servactory) of a Servactory service | `422: Already paid` |
| An exception that Rails [maps to a status](#a-status-for-your-own-exception), such as `ActiveRecord::RecordNotFound` | `404: Request rejected: Not Found` |
| `Validation` or a version error from another contract that the service calls | 500 |
| Any other exception | 500, except in [some lambdas](#when-a-lambda-fails) |

Only `Failure` and a failure of Servactory show their text. To tell the client why a model is not valid, raise a `Failure`:

```ruby
# app/services/posts/create_service.rb
class Posts::CreateService
  def self.call(params:)
    Post.create!(params)
  rescue ActiveRecord::RecordInvalid => error
    raise Treaty::Exceptions::Failure, error.record.errors.full_messages.to_sentence
  end
end

# { "title": "Hi" } => 422: Title is too short (minimum is 5 characters)
```

Do not raise `Rejection` itself: without another exception in its `cause` the client gets 500.

### Failures of Servactory

Whatever Servactory turns into its `Failure` is a refusal: `fail!`, an exception listed in `fail_on!` and, inside `wrap_in` without `rollback`, any error but the three named below. The client gets 422 with its text:

```ruby
# app/services/orders/pay_service.rb
class Orders::PayService < Servactory::Base
  input :params, type: Hash

  output :id, type: Integer

  fail_on! PaymentDeclined

  stage do
    wrap_in ->(methods:, **) { ActiveRecord::Base.transaction { methods.call } }

    make :find_order
    make :charge
  end

  private

  def find_order
    outputs.id = Order.find(inputs.params[:id]).id
  end

  def charge
    raise PaymentDeclined, "No money on the card"
  end
end

# { "id": 1 } => 422: No money on the card
# { "id": 7 } => 422: Couldn't find Order with 'id'=7
```

A failure of the database gets to the client in the same way. To answer it as outside of `wrap_in`, raise the error again in `rollback`:

```ruby
stage do
  wrap_in ->(methods:, **) { ActiveRecord::Base.transaction { methods.call } }
  rollback :raise_again

  make :find_order
  make :charge
end

def raise_again(error)
  raise error
end

# { "id": 1 } => 422: No money on the card
# { "id": 7 } => 404: Request rejected: Not Found
```

Three exceptions are always answered as if Servactory had not wrapped them: a `NameError`, such as `undefined method 'title' for nil`, an exception of Treaty and the one of `success!`, which Servactory takes for an error inside `wrap_in`. Call `success!` outside of it.

### A Status for Your Own Exception

Rails maps exceptions to statuses in `rescue_responses`:

```ruby
# config/application.rb
config.action_dispatch.rescue_responses["PaymentDeclined"] = :payment_required
config.action_dispatch.rescue_responses["OutOfStock"] = :conflict
```

To show the text of an exception, make it a subclass of `Failure`. It still needs its line in `rescue_responses`, or the client gets 500:

```ruby
# app/errors/out_of_stock.rb
class OutOfStock < Treaty::Exceptions::Failure
end

# raise PaymentDeclined, "No money on the card" => 402: Request rejected: Payment Required
# raise OutOfStock, "Sold out" => 409: Sold out
```

A handler for `Failure`, below the one for `Rejection`, can choose the status by the type of `fail!`:

```ruby
rescue_from Treaty::Exceptions::Failure do |error|
  status = error.cause.try(:type) == :not_found ? 404 : error.status

  render json: { error: { message: error.message } }, status: status
end

# fail!(:not_found, message: "No such post") => 404: No such post
# The same inside wrap_in without rollback => 422: No such post
```

Inside `wrap_in` without `rollback` Servactory replaces the type with `:base`.

## When a Lambda Fails

| Lambda | In `request` | In `response` |
|---|---|---|
| `transform:` | 422 with its `message:` or with `Transform failed for attribute 'price'` | 500 |
| `computed:` with `message:` | 422 with this message | 500 |
| `computed:` without `message:` | 500 | 500 |
| `default:`, `if:`, `unless:` | 500 | 500 |
| `message:` | The client gets the usual message instead | The same in the log |

In `request` a lambda can also [refuse](#refuse-from-your-own-code). An exception that Rails maps to a status keeps it, unless the option has a `message:`, and a `Failure` always keeps its text.

In `response` the client gets 500 after a refusal too: the service has already done its work.

## Find the Cause

With a handler for `Rejection`:

| What has happened | In the log | In `Rails.error` |
|---|---|---|
| `Definition`, `Execution` | The exception | Yes |
| An exception that Rails maps to a status, an exception that Servactory made a failure of, a failed `transform:`, a failed `computed:` with `message:` | One line of the level `info` | No |
| Any other refusal | Nothing from Treaty. Rails 8.1 writes a line of its own | No |
| A failed `message:` | One line of the level `error` | Yes |

The message names the original exception, the place in your code and, for the service and the response, the contract. Elsewhere it names the attribute, the `provide` source or the option:

```text
Posts::ShowTreaty, version 1: Service raised KeyError (key not found: :id), app/services/posts/show_service.rb:4:in 'Hash#fetch'
```

`<-` means "caused by". The place belongs to the first exception, here to `SyncError`:

```text
Posts::ShowTreaty, version 1: Service raised SyncError (closed) <- ActiveRecord::RecordNotFound (No calendar), app/services/sync.rb:7:in 'Sync.call'
```

### Values in the Log

`config.filter_parameters` does not hide a value in the text of an exception, and `Integer(value)` or `JSON.parse(value)` puts it there. Raise an exception with a text of your own, and add `cause: nil` to leave out the original one:

```ruby
request do
  string :card, transform: ->(value:) do
    Integer(value)
  rescue ArgumentError
    raise ArgumentError, "not a number", cause: nil
  end
end

# { "card": "4242x" } => 422: Transform failed for attribute 'card'
# In the log: Transform failed for attribute 'card'. ArgumentError (not a number)
```

With a handler for `Rejection` a failed `cast:` in `request` does not put the value in the log. In `response` its message shows it.

## What a Message Means

[Mistakes in a Declaration](./attributes.md#mistakes-in-a-declaration) lists the messages that you get when a contract is loaded. These come on a request, and the client sees them:

| Message | Cause | What to do |
|---|---|---|
| `Attribute 'page' must be an Integer, got String` | Values from the URL are strings | Declare `string :page, cast: :integer` |
| `Attribute 'post' is required but was not provided or is empty`, although the client sends it | The request has no `Content-Type: application/json` | Send the header |
| `Attribute 'status' must be one of: draft, published. Got: ''` | A form sends its empty fields | Add `""` to [the list](./options.md#in) |
| `Cast failed for attribute 'starts_at' from 'string' to 'datetime'`, although the date is correct | In a query string `+` means a space, so `+03:00` loses its sign | Send `%2B03:00` |
| `Specified version is required for validation` | The client names no version, or `config.version` does not find it | Mark a version with `default: true`, or correct `config.version` |
| `Version v2 not found in treaty definition` | The client sends the number with a letter | Remove the letter in [`config.version`](./versioning.md#where-the-version-comes-from) |
| `Version 2 not found in treaty definition`, although the API has it | This contract has only version 1 | [Declare both](./versioning.md#an-action-that-has-not-changed) |
| `Request rejected: Not Found` | Your code raised an exception that Rails maps to a status | Look for it in the log |

These are in the log, and the client gets 500:

| Message | Cause | What to do |
|---|---|---|
| `Posts::ShowTreaty, version 1, response: Attribute 'id' must be a String, got Integer` | The service returns another type | Declare `integer :id`, or add `cast: :string` to it |
| `Posts::IndexTreaty, version 1: Service must return a Hash or an object with fields, got Array` | The list has no name | Return `{ posts: posts }` and declare `array :posts` |
| `Inventory item 'user' not found. Available items: current_user` | The controller does not provide this name | Add `provide :user`, or correct the name in the service |
| `Conditional evaluation failed for attribute 'published_at'. NoMethodError (undefined method 'downcase' for nil)` | An optional attribute was not sent, so the lambda gets `nil` | Write `status&.downcase` |
| `Translation missing: de.treaty.…` | There is no text in this language | [Translate](#translate-the-messages) it |

## Translate the Messages

All texts are in [`config/locales/en.yml`](../config/locales/en.yml). Copy a key to a locale file of your application and keep the names in `%{…}`:

```yaml
# config/locales/treaty.de.yml
de:
  treaty:
    attributes:
      validators:
        required:
          blank: "Attribut '%{attribute}' ist erforderlich, wurde aber nicht angegeben oder ist leer"

# {} => 422: Attribut 'title' ist erforderlich, wurde aber nicht angegeben oder ist leer
```

The same key under `en:` changes the English text.

Keep `%{exception}` in a text that has it: without it the log may not show why the code failed.

A text about an option can also use the arguments from [Your Own Messages](./options.md#your-own-messages), such as `%{value}`. With any other name the client gets 500.

Treaty has only English texts. Use them as the fallback, or a text you have not translated is `Translation missing: de.treaty.…`:

```ruby
# config/application.rb
config.i18n.available_locales = %i[en de]
config.i18n.default_locale = :de
config.i18n.fallbacks = [:en]
```

### The Language of a Request

Treaty uses `I18n.locale`. Here it comes from `?locale=de` or from the header `Accept-Language`:

```ruby
# app/controllers/application_controller.rb
class ApplicationController < ActionController::API
  around_action :switch_locale

  private

  def switch_locale(&action)
    locale = params[:locale] || request.headers["Accept-Language"].to_s[/\A[a-z]{2}/]
    locale = I18n.default_locale unless I18n.available_locales.map(&:to_s).include?(locale.to_s)

    I18n.with_locale(locale, &action)
  end
end

# POST /posts?locale=de => 422: Attribut 'title' ist erforderlich, wurde aber nicht angegeben oder ist leer
# Accept-Language: de-DE,de;q=0.9 => 422: Attribut 'title' ist erforderlich, wurde aber nicht angegeben oder ist leer
# POST /posts?locale=en => 422: Attribute 'title' is required but was not provided or is empty
```

Set `config.i18n.available_locales` as above. Without it Rails adds the languages of all gems, and their clients get `Translation missing`.

### Your Own Message in Several Languages

Call `I18n.t` in a lambda. A string is translated only once, when the contract is loaded:

```ruby
request do
  string :title, required: { is: true, message: -> { I18n.t("posts.title_missing") } }
end
```

```yaml
# config/locales/posts.de.yml
de:
  posts:
    title_missing: "Bitte einen Titel angeben"

# {} => 422: Bitte einen Titel angeben
```

## See Also

- [Contracts](./contracts.md) - Requests, responses, services and controllers
- [Attributes](./attributes.md) - Types, nested data and entities
- [Options](./options.md) - Checks and transformations of values
- [Versioning](./versioning.md) - Choosing, adding and removing versions
- [Recipes](./recipes.md) - Lists, nested data, Servactory and tests

[← Back to Documentation](./README.md)
