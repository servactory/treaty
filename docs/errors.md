# Errors

When something goes wrong, Treaty raises an exception, and its class says who has to fix the problem:

| Exception | Who fixes it | Status |
|---|---|---|
| `Treaty::Exceptions::Rejection` | The client: the request is refused | Usually 4xx, the message is safe to show |
| `Treaty::Exceptions::Definition` | The author of the contract: it is declared incorrectly | The contract is not loaded, or 500 |
| `Treaty::Exceptions::Execution` | The author of the application code: a service, a lambda or a method of an object that they returned has failed, or they returned the wrong thing | 500 |

All three inherit from `Treaty::Exceptions::Base`. The message says where the problem is.

## Answer the client

One handler is enough for all actions:

```ruby
# app/controllers/application_controller.rb
class ApplicationController < ActionController::API
  rescue_from Treaty::Exceptions::Rejection do |error|
    render json: { error: { message: error.message } }, status: error.status
  end
end
```

```json
{ "error": { "message": "Attribute 'title' is required but was not provided or is empty" } }
```

The subclasses of `Rejection` tell the reasons apart:

| Exception | Status | Reason |
|---|---|---|
| `Validation` | 422 | The data does not match `request` |
| `SpecifiedVersionNotFound` | 400 | The request names no version, and the contract has no default one |
| `VersionNotFound` | 404 | The request names a version that the contract does not have |
| `Deprecated` | 410 | The version is there, but it is [switched off](./versioning.md#deprecated) |
| `Failure` | 422 | The service has refused |
| `Rejection` itself | The one Rails has for the exception | [An exception with a status](#refuse-from-your-own-code), such as `ActiveRecord::RecordNotFound` |

With `SpecifiedVersionNotFound` the client has to name a version, with `VersionNotFound` to correct it, and with `Deprecated` to move to another one.

Treaty stops at the first mistake, so the message names one attribute even if several are wrong.

**Do not rescue `Definition` and `Execution`.** The client cannot fix them, and their messages are written for you: they can hold the text of the original exception and the path of a file, so do not show them to the client. Rails answers with 500 without the message, writes the exception to the log and reports it to `Rails.error`. An exception that `rescue_from` has handled is not reported.

If you have a handler for `StandardError`, put it above the one for `Rejection`: Rails takes the last one that matches. A handler for `ActiveRecord::RecordNotFound` is not called for an error from a service once there is one for `Rejection`: Rails looks for a handler of the exception itself first, and then of its `cause`.

### Without a handler

The status is the same, but the client does not learn the reason. In production a client that asks for JSON gets the text of the status:

```json
{ "status": 422, "error": "Unprocessable Content" }
```

Rack before 3.1 calls this status `Unprocessable Entity`, here and in `Request rejected: …`.

Other clients get `public/422.html`, or an empty body if there is no such file. The answers to `Definition` and `Execution` look the same way, with the status 500. In development Rails shows its page with the error.

For an exception such as `ActiveRecord::RecordNotFound` the client gets 404, but the log says `Completed 422`: Rails takes the status for this line from the class `Rejection` and not from its `cause`. For all other refusals the log and the answer have the same status.

### List the versions in the answer 404

A handler for one subclass goes below the one for `Rejection`:

```ruby
# app/controllers/application_controller.rb
class ApplicationController < ActionController::API
  rescue_from Treaty::Exceptions::Rejection do |error|
    render json: { error: { message: error.message } }, status: error.status
  end

  rescue_from Treaty::Exceptions::VersionNotFound do |error|
    versions = treaty_class.info.versions.reject { |version| version[:deprecated] }.map { |version| version[:version] }

    render json: { error: { message: error.message, versions: versions } }, status: error.status
  end
end
```

```json
{ "error": { "message": "Version 5 not found in treaty definition", "versions": ["2", "3"] } }
```

`treaty_class` finds the contract by name. It does not know about a class in the second argument of `treaty`.

## Refuse from your own code

A service, a source of `provide` and a lambda of a contract can refuse a request. What they raise decides the answer:

| Raised | Becomes | The client sees |
|---|---|---|
| `fail!(message: "Already paid")` in a service of Servactory | `Failure`, 422 | `Already paid` |
| `raise Treaty::Exceptions::Failure, "Already paid"` | `Failure`, 422 | `Already paid` |
| An exception that has a status in Rails, such as `ActiveRecord::RecordNotFound` | `Rejection` with this status | `Request rejected: Not Found` |
| Any other `StandardError` | `Execution`, 500 | No message |

`Failure` is for a text that the client should read. For example, a failed validation of a model is only `Request rejected: Unprocessable Content`. To pass its messages on, raise a `Failure` with them:

```ruby
# app/services/posts/create_service.rb
class Posts::CreateService
  def self.call(params:)
    Post.create!(params)
  rescue ActiveRecord::RecordInvalid => error
    raise Treaty::Exceptions::Failure, error.record.errors.full_messages.to_sentence
  end
end
```

```json
{ "error": { "message": "Title is too short (minimum is 5 characters)" } }
```

Raise `Failure` and not `Rejection`: Rails takes the status of a `Rejection` from its `cause`, and without one it answers with 500.

### A status for your own exception

Rails keeps the statuses of exceptions in `rescue_responses`:

```ruby
# config/application.rb
config.action_dispatch.rescue_responses["PaymentDeclined"] = :payment_required
```

With this line `raise PaymentDeclined` in a service is a 402 with `Request rejected: Payment Required`. The text of the exception does not get to the client, only to the log.

Any status works here, 5xx too. `:service_unavailable` makes the exception a `Rejection` with 503. The handler answers it, and it is not reported to `Rails.error`.

To send your own text with your own status, inherit from `Failure`. The subclass needs a status as well, because Rails looks for the exact name of the class. Without it the answer is 500, although the client sees the text:

```ruby
# config/application.rb
config.action_dispatch.rescue_responses["OutOfStock"] = :conflict
```

```ruby
# app/errors/out_of_stock.rb
class OutOfStock < Treaty::Exceptions::Failure
end
```

`raise OutOfStock, "Sold out"` is a 409 with `Sold out`.

### A status by the type of `fail!`

`fail!` of Servactory takes a type, `fail!(:not_found, message: "No such post")`. The original exception is in `cause`, so a handler can choose the status:

```ruby
# app/controllers/application_controller.rb
class ApplicationController < ActionController::API
  rescue_from Treaty::Exceptions::Rejection do |error|
    render json: { error: { message: error.message } }, status: error.status
  end

  rescue_from Treaty::Exceptions::Failure do |error|
    status = { not_found: 404, conflict: 409 }.fetch(error.cause.try(:type), error.status)

    render json: { error: { message: error.message } }, status: status
  end
end
```

### After the service has answered

Once the service has returned, a request cannot be refused any more. An answer that does not match `response` is an `Execution`, and so is any `StandardError` in a lambda of `response` or in a method of an object that the service returned, `RecordNotFound` and `Failure` too. The client has sent a correct request, and the service may already have changed the data.

### A service that calls another contract

If the inner contract refuses with `Failure` or with an exception that has a status, the client gets this refusal. If it rejects the data or the version, the result is an `Execution`: they come from your service, not from the client.

## When a lambda fails

The table is about an exception without a status in Rails, such as `KeyError`:

| Lambda | In `request` | In `response` |
|---|---|---|
| `transform:` | 422 with its `message:` or with `Transform failed for attribute 'price'` | 500 |
| `computed:` with `message:` | 422 with this message | 500 |
| `computed:` without `message:` | 500 | 500 |
| `default:`, `if:`, `unless:` | 500 | 500 |
| `message:` | The answer does not change, and the usual text takes the place of yours | The same |

`transform:` gets what the client has sent, so the client can correct it. The other lambdas build a value or a condition, and their failure is most likely a bug in the contract.

An exception that has a status keeps it in `request`, unless the option has a `message:`: then the answer is 422 with it. `Failure` is always 422 with its own text.

`config.version`, `deprecated` and `default:` of a version and the sources of `provide` follow the table from [Refuse from your own code](#refuse-from-your-own-code).

## Find the cause

| What has happened | In the log | In `Rails.error` |
|---|---|---|
| `Definition`, `Execution` | Rails writes the exception | Yes |
| `Rejection` from an exception of your code, a failed `transform:` or `computed:` with a `message:` | One line of the level `info` with the class, the text and the place | No |
| Any other refusal: wrong data, a version, `Failure` | Treaty writes nothing | No |
| `message:` fails | One line of the level `error` | Yes, with `handled: true` |

The rows about refusals assume a handler for `Rejection`. Without one Rails writes every refusal to the log like any other exception, and where code reloading is on, as in development, it reports the refusal to `Rails.error` too.

If an exception has led to a `Definition` or an `Execution`, the message names it with its text and with the place in your code where it was raised:

```text
Treaty::Exceptions::Execution (Posts::ShowTreaty, version 1: Service raised KeyError (key not found: :id), app/services/posts/show_service.rb:4:in 'Hash#fetch')
```

If that exception has a `cause`, the message names the whole chain, the last one raised first. `<-` means "caused by", and the place is where the exception named first was raised:

```text
Treaty::Exceptions::Execution (Posts::ShowTreaty, version 1: Service raised SyncError (closed) <- ActiveRecord::RecordNotFound (No calendar), app/services/sync.rb:7:in 'Sync.call'):
```

`Rails.backtrace_cleaner` decides which lines are yours. By default they are those in `app`, `config`, `lib` and `test`; to add others, such as `packs`, replace its silencer. If it keeps no line, the place is the first line outside of Treaty, often one of a gem. If only Treaty and Ruby itself were running, as for `"ten"` with `cast: :integer`, there is none.

The original exception is also in the `cause` of the `Definition` or the `Execution`, with its whole stack. These two have no `cause` if the chain holds a refusal, `fail!` of Servactory or an exception with a status, such as `ActiveRecord::RecordNotFound` here: `rescue_from` looks at `cause` as well and would take the failure for a refusal. Rails then writes no lines of the stack to the log. They are in the `backtrace` of the exception that `Rails.error` gets.

The line of the level `info` is built like these messages. It explains what the client does not see:

```text
Posts::ShowTreaty, version 1: Service raised ActiveRecord::RecordNotFound (Couldn't find Post with 'id'=7), app/services/posts/show_service.rb:4:in 'Posts::ShowService.call'
```

### Values in the log

The text of the original exception gets to the log as it is, and `config.filter_parameters` does not hide a value in it. In a `transform:`, `Integer(value)` and `JSON.parse(value)` quote the value. If it must not get into the log, raise an exception with a text of your own. Inside a `rescue` add `cause: nil`, as the line names the whole chain: `raise ArgumentError, "not a number", cause: nil`.

A `cast:` that rejects what the client sent writes no line, so the value stays out of the log if `Rejection` has a handler. Without one Rails 7.2 and later write the `cause`, which quotes the value. In a response and for the result of `computed:` the message itself shows the value:

```text
Treaty::Exceptions::Execution (Posts::ShowTreaty, version 1, response: Cast failed for attribute 'page' from 'string' to 'integer'. ArgumentError (invalid value for Integer(): "ten"))
```

## What a message means

Mistakes that are found when a contract is loaded are described in [Mistakes in a declaration](./attributes.md#mistakes-in-a-declaration). These ones you meet on a request. The client gets the first group:

| Message | Cause | What to do |
|---|---|---|
| `Attribute 'page' must be an Integer, got String` | `?page=2` arrives as a string, like everything in the route and in the query | Declare `string :page, cast: :integer` |
| `Attribute 'post' is required but was not provided or is empty`, although the client sends it | The request has no `Content-Type: application/json`, so Rails has not read the body as JSON | Send the header |
| `Attribute 'status' must be one of: draft, published. Got: ''` | A form sends an empty field: `?status=` | Add `""` to the list, as in the [recipe](./recipes.md#a-list-with-pages-filters-and-sorting), or do not send the field |
| `Cast failed for attribute 'starts_at' from 'string' to 'datetime'` | The date is in a form that [`cast:`](./options.md#cast) does not read, such as `01.03.2026`. Or it is in the query, `?starts_at=2025-01-15T10:30:00+03:00`, where `+` means a space, so the offset arrives without its sign | Send `2025-01-15T10:30:00+03:00`, and in the query write `%2B` in place of `+` |
| `Specified version is required for validation` | The client names no version, or `config.version` does not find it | Mark a version with `default: true`, or check `config.version` |
| `Version v2 not found in treaty definition` | `config.version` returns the number with a letter | Remove the letter: `controller.request.headers["X-Api-Version"].to_s.delete_prefix("v")` |
| `Version 2 not found in treaty definition`, although the API has it | This contract has only version 1 | [Declare both versions](./versioning.md#an-action-that-has-not-changed) |
| `Request rejected: Not Found` | An exception with a status in Rails | The line of the level `info` names it |

The second group is in the log, and the client gets 500:

| Message | Cause | What to do |
|---|---|---|
| `Posts::ShowTreaty, version 1: Service raised KeyError (key not found: :id), app/services/posts/show_service.rb:4:in 'Hash#fetch'` | The service has failed | Correct the line that the message names |
| `Posts::ShowTreaty, version 1, response: Attribute 'id' must be a String, got Integer` | The service returns another type than `response` declares | Declare `integer :id`, or `integer :id, cast: :string` for a string |
| `Posts::IndexTreaty, version 1: Service must return a Hash or an object with fields, got Array` | The service returns a list without a name | Return `{ posts: posts }` and declare `array :posts` |
| ``Posts::ShowTreaty, version 1: Executor `POSTS` must be a Proc, Class or Module, got: Hash`` | The string in `delegate_to` is the name of a constant that is not a service | Correct the name |
| `Inventory item 'user' not found. Available items: current_user` | The service asks for a name that the controller does not provide | Add `provide :user`, or correct the name in the service |
| `Posts::ShowTreaty, version 1: Checking the data raised NoMethodError (undefined method 'cents' for an instance of Post), app/models/money.rb:7:in 'Money#=='` | A method of an object that the service or a lambda returned has failed. Treaty calls some itself, such as `==` and `to_s` | Correct the method at the end of the message. For example, `==` has to accept an object of any class: `other.is_a?(Money) && cents == other.cents` |
| `Conditional evaluation failed for attribute 'published_at'. NoMethodError (undefined method 'downcase' for nil), app/treaties/posts/create_treaty.rb:5:in 'block (3 levels) in <class:CreateTreaty>'` | The lambda calls a method of an optional attribute that was not sent | Use `&.` in the lambda: `status&.downcase` |
| `Translation missing: de.treaty.…` | There is no text in this language | See [Translate the messages](#translate-the-messages) |

## Translate the messages

All texts, for clients and for developers, are in one file, [`config/locales/en.yml`](../config/locales/en.yml). They are taken in the language of `I18n.locale`. To translate a text, copy its key to a locale file of your application and leave the names in `%{…}` as they are:

```yaml
# config/locales/treaty.de.yml
de:
  treaty:
    attributes:
      validators:
        required:
          blank: "Attribut '%{attribute}' ist erforderlich, wurde aber nicht angegeben oder ist leer"
        type:
          mismatch:
            integer: "Attribut '%{attribute}' muss eine Ganzzahl sein, ist aber %{actual_type}"
```

The same way you change an English text: define its key under `en:`.

The text about a value that an option has rejected can also use the arguments of this option from the [table](./options.md#your-own-messages), such as `%{value}` or `%{format_name}`. `%{attribute}` is the whole path here. With `%{value}` the client sees what was sent.

Any other name in `%{…}` is an error, and the client gets 500 instead of the text. For a text about an attribute the message begins with `Posts::CreateTreaty, version 1: Checking the data raised I18n::MissingInterpolationArgument (missing interpolation argument :name in "%{name} is missing"`. For a name that I18n keeps for itself, such as `%{format}` in place of `%{format_name}`, it is `I18n::ReservedInterpolationKey (reserved key :format used in "%{format} is missing")`.

Treaty has only English texts. If a key has no translation, the message is `Translation missing: de.treaty.…`, also in the errors for you. An application without English has to translate the whole file. If English is among its languages, it can take the place of what is missing:

```ruby
# config/application.rb
config.i18n.available_locales = %i[en de]
config.i18n.default_locale = :de
config.i18n.fallbacks = [:en]
```

The texts are loaded together with the application. In a script that only calls `require "treaty"` every message is `Translation missing`.

### The language of a request

The language comes from `?locale=de` or from the header `Accept-Language`:

```ruby
# app/controllers/application_controller.rb
class ApplicationController < ActionController::API
  around_action :switch_locale

  rescue_from Treaty::Exceptions::Rejection do |error|
    render json: { error: { message: error.message } }, status: error.status
  end

  private

  def switch_locale(&action)
    locale = params[:locale] || request.headers["Accept-Language"].to_s[/\A[a-z]{2}/]
    locale = I18n.default_locale unless I18n.available_locales.map(&:to_s).include?(locale.to_s)

    I18n.with_locale(locale, &action)
  end
end
```

| Request without `title` | Message |
|---|---|
| `POST /posts?locale=de` | `Attribut 'title' ist erforderlich, wurde aber nicht angegeben oder ist leer` |
| `POST /posts` with `Accept-Language: de-DE,de;q=0.9` | The same |
| `POST /posts?locale=en` | `Attribute 'title' is required but was not provided or is empty` |

List the languages in `config.i18n.available_locales`, as above. Without the list Rails also counts the languages for which only some gem has texts, and their clients would see `Translation missing`.

### Your own message in several languages

Take the text of a `message:` from a locale file in a lambda. A string would be translated once, when the contract is loaded:

```ruby
# app/treaties/posts/create_treaty.rb
class Posts::CreateTreaty < ApplicationTreaty
  version 1, default: true do
    request do
      string :title, required: { is: true, message: -> { I18n.t("posts.title_missing") } }
    end

    response 204
    delegate_to -> {}
  end
end
```

```yaml
# config/locales/posts.de.yml
de:
  posts:
    title_missing: "Bitte einen Titel angeben"
```

[Your own messages](./options.md#your-own-messages) lists the arguments that the lambda can take.
