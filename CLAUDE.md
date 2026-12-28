This file has the rules for code, tests and texts. How Treaty behaves is described in `docs/`, how to run the checks and send a change in `CONTRIBUTING.md`.

## Required or Optional

An attribute without `:required` and `:optional` is

- required in `request`
- optional in `response`
- required in an entity, also when `response` uses the entity

A group, `object :_self` outside of an array, is required everywhere unless it is marked `:optional`.

## A New Option

1. Write a subclass of `Option::Base` in `lib/treaty/entity/attribute/option/`, in `validators/` or `modifiers/`. `validate_schema!` checks the declaration, and `validate_value!` or `transform_value` works with the data. An optional attribute can be `nil` there. A validator also has `validate_default!`, which checks a constant `default:`. It is called only if the attribute has neither `cast:` nor `transform:`, and for a new modifier it is never called.
2. Register it at the end of `option/registry.rb`. `position` sets the order, except for `computed:` and `default:`, whose place is fixed.
3. Add its texts to `config/locales/en.yml`.

Nothing else in the code of `lib/` changes. If the option seems to need a change in `validation/`, stop and ask.

Then add what the new option makes incomplete:

- a test of its class in `spec/treaty/entity/attribute/option/` with the shared examples `an option on every level`, and cases of a wrong declaration in `spec/treaty/entity/attribute/base_declaration_spec.rb`
- the lists of options in the expected errors of `base_declaration_spec.rb` and `tools/collection_rules_spec.rb` in `spec/treaty/entity/attribute/`
- the table in "All Options" and an entry in `docs/options.md`
- in `docs/options.md` also:
  - the section "Order"
  - the sentence in "`default`" about what a constant is checked against
  - the table of arguments in "Your Own Messages"
  - if the option checks a value, what "Which Option to Choose" and "A Check of Your Own" say about checks that no option has
  - if the option takes a lambda, the sections "What Lambdas See" and "If a Lambda Fails"
- if the option takes a lambda, the section "When a Lambda Fails" in `docs/errors.md`
- the order of checks in the comment of `Option::Base` and, for a validator, what a constant must suit in the comment of `DefaultModifier`
- the options listed in the comment of `string` in `dsl/types.rb` and, if `message:` gets a new argument, the comment of `Option::Base`

## A New Type

It needs its classes in `TypeValidator::CLASSES`, a method in `dsl/types.rb`, a text `type.mismatch.<type>` in `config/locales/en.yml` and an entry in `spec/support/type_catalog.rb`. Without the entry the specs that go through all types do not load.

Then add what the new type makes incomplete:

- a group with the shared examples `a type` in `spec/treaty/entity/attribute/option/validators/type_validator_spec.rb`
- the lists after `Allowed types:` in the expected errors of `spec/treaty/entity/attribute/base_declaration_spec.rb`
- the table in "Types" in `docs/attributes.md` and the list of types in the comment of `TypeValidator`

`cast:` does not know the new type, and a contract that uses both is an error. Whether to convert it is a separate decision. If it is needed, change:

- `ALLOWED_CAST_TYPES`, `CONVERSIONS` and the comment in `cast_modifier.rb`, and its specs
- `castable` in `spec/treaty/entity/attribute/base_declaration_spec.rb`
- the two tables in "`cast`" in `docs/options.md`

## Errors

- All texts of errors are in `config/locales/en.yml`. There is no English text in a `raise` and no `default:` in `I18n.t`.
- Write the key in full, so that a search finds it. Only `type.mismatch.<type>` is put together in the code.
- Applications translate the texts: renaming a key or a name in `%{…}` is a breaking change.
- Build a new text like the ones around it: `Attribute '…' must be …`, `Option '…' for attribute '…' must be …`, `Got: …`.
- Name the whole path of an attribute: `post.tags[1]`, not `tags`.
- A text for the client has neither the value that was sent nor the text of an internal error. Exceptions: `in:` shows the value, and an unknown version is shown as it was sent.
- An error of a service or a response begins with the contract and the version, `Posts::ShowTreaty, version 1: …`: its backtrace does not lead there. An error of `inventory` does without them.
- Choose the class by who has to fix the problem: `Rejection` and its subclasses - the client, `Definition` - the author of the contract, `Execution` - the author of the application code.
- Wrong data in a request are a mistake of the client, in a response a bug of the application. An option therefore does not name the class: it calls `reject!` for data and `reject_declaration!` for a wrong declaration.
- Call code of the application, a service or a lambda, only through `Treaty::Boundary`. In an option `run` does it. Do not wrap calls of methods of a value, such as `==` and `to_s`: `Validation::Base#validate!` passes whatever they raise through the boundary.
- Raise `Execution` only with `Treaty::Boundary.break!` and pass it the rescued exception, in an option as `cause:` of `reject!`: an exception that is not passed does not become the `cause`, even inside `rescue`.
- Pass strings to `I18n.t`, not objects of the application: I18n calls whatever responds to `call`.

## Tests

- A change of behavior comes with a test that fails without it.
- The code works on every Ruby and Rails that `treaty.gemspec` allows. CI checks them.
- A test declares a small contract of its own: `build_contract`, `define_treaty` or `define_entity` from `spec/support/contract_helper.rb`. The matchers are in `spec/support/matchers/`.
- `spec/sandbox` is a test application, not a model: some of its code is wrong on purpose. Take examples from `docs/`, and add no contracts to the sandbox for a new test.
- A test stands in `spec/treaty/` where its class stands in `lib/treaty/`, and describes this class, not a text: `action/result_spec.rb` has `RSpec.describe Treaty::Action::Result`.
- Take the class that does the work. If several do it together, take the one that calls them. `Treaty` itself is only for the whole gem.
- A class has one file with a group for each topic. A topic that outgrows it gets a file next to it, such as `base_lambda_spec.rb`. A file about one method names it: `RSpec.describe Treaty::Action::Base, ".call!"` in `base_call_spec.rb`.
- `requests/` has whole requests through a controller and describes them in words. `treaties/`, `entities/` and `controllers/` belong to the sandbox.
- After `rubocop:disable` write only the name of the rule. A reason that is not obvious goes in a comment above.
- `gemfiles/` is generated: change `Appraisals`, then run `bundle exec appraisal generate` and `bundle exec rubocop -A gemfiles`.

## Comments

- Ask of every line what the reader loses without it. If nothing, remove it: do not retell the code, praise it, tell its history or list who calls it.
- Every class and module has a description: what it is for and what is not obvious about it. Exceptions: a module that is only a namespace, and `version.rb`, where the names say it all. `bundle exec rubocop --only Style/Documentation lib` finds what is missing.
- Every public method has the tags that apply: `@param`, `@return`, `@yieldparam`, `@raise`. There is no RBS, so the types are written only here.
- Every private method has one line without tags: what it returns, on what condition or what it is for. Only a reason may take more lines.
- `@return [void]` means that the result is not to be used. `@raise` names the condition, unless the description makes it clear or the method only passes on the errors of what it calls.
- Describe methods made by `def_delegators` with `@!method`, and the members of a `Data` with `@attr_reader`.
- What an application uses has an `@example` of its usual use. A second one shows a different case.
- `@api private` stands below the description, not in place of it. YARD passes it on to what is inside: if something there is for applications, tag single methods.
- An option says what it does with a value, `nil` and `""`, which values it accepts, what its lambda receives and what happens when it fails. What all options share is in `Option::Base`, what all types share at the method `string`.
- An exception says who raises it and when, how to fix the cause, and shows an example with the text. It names another one it is easy to confuse with.
- Inside a method a comment gives a reason or a warning, above the line it explains.
- In a test a comment says where a value comes from or why an example is skipped, in `spec/sandbox` what is wrong on purpose.
- Check every statement against the code and run every example. Do not write a reason you cannot confirm.
- Before you rewrite or remove a comment, keep what is true and useful in it. In configuration files leave comments as they are.
- The only marker is `TODO`, with an action and a condition to check: `TODO: Remove this method when required_ruby_version reaches 4.0.`
- English, present tense, full sentences, ASCII only, up to 120 characters in a line. Code in backticks, classes and methods in `{…}`. No headings, tables or separator lines; a list is fine when the reader picks a value from it.

## Documentation

- A change of behavior corrects `docs/` and `README.md` in the same pull request.
- Each subject is described in one file. Elsewhere, link to it.
- Describe what the gem does, not what it did before. There is no changelog and there are no migration notes.
- Run every example and show what comes out: the tests do not run them.
- Do not advertise, and leave out a sentence that the reader would not miss.
- A page of `docs/`: the title `#`, `[← Back to Documentation](./README.md)`, one or two sentences on what it is about, then sections `##`.
- A section: one or two sentences, an example, its result in a comment below. A table when the reader picks from a list.
- In a result JSON is what the client sends or gets, a Ruby hash is what the service receives or returns, and the text after `500:` goes to the log.
- A page ends with `## See Also`, links as `name - short phrase`, and the same link back.
- Headings are capitalized as in the README: `Quick Start`. A heading taken from the code is written as code.

## Pull Request

- It has one label from `.github/release.yml`, and `breaking-change` wins over the others. If you cannot set it, name it in the description.
- The description lists every breaking change: what stops working and what to write instead. Users learn about it only there.

## Ask the Maintainer First

Do not do this on your own, even if it looks like a cleanup:

- delete a test, a configuration file, a setting or a commented-out block
- change `.rubocop.yml`; correct the code instead
- change the version of the gem, run `bin/release` or publish anything
- raise a lower bound in `treaty.gemspec`
