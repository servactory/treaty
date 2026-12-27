Before changing code, read @CONTRIBUTING.md

This file lists what is easy to get wrong. How Treaty behaves is described in `docs/`.

## Required or optional

An attribute without `:required` and `:optional` is

- required in `request`
- optional in `response`
- required in an entity, also when `response` uses the entity

A group, `object :_self` outside of an array, is required everywhere unless it is marked `:optional`.

## Where not to learn from

`spec/sandbox` is a test application, not a model. It covers unusual cases, and some of its code is wrong on purpose. Take examples from `docs/`, they have been run.

## A new option

1. Write a subclass of `Option::Base` in `lib/treaty/entity/attribute/option/`, in `validators/` or `modifiers/`. `validate_schema!` checks the declaration, and `validate_value!` or `transform_value` works with the data. An optional attribute can be `nil` there. A validator also has `validate_default!`, which checks a constant `default:`. It is called only if the attribute has neither `cast:` nor `transform:`, and for a new modifier it is never called.
2. Register it at the end of `option/registry.rb`. `position` sets the order, except for `computed:` and `default:`, whose place is fixed.
3. Add its texts to `config/locales/en.yml`.

Nothing else in the code of `lib/` changes. If the option seems to need a change in `validation/`, stop and ask.

Then add what the new option makes incomplete:

- a file in `spec/options/` with the shared examples `an option on every level`, and cases of a wrong declaration in `spec/definitions/options_spec.rb`
- the lists of options in the expected errors of `options_spec.rb` and `containers_spec.rb` in `spec/definitions/`
- the table, the list of known options and an entry in `docs/options.md`, and the options named in `README.md`
- in `docs/options.md` also the section "Order", the sentence in "default" about what a constant is checked against, the table of arguments in "Your own messages" and, if the option checks a value, what "Which option to choose" and "A check of your own" say about checks that no option has
- the order of checks in the comment of `Option::Base` and, for a validator, what a constant must suit in the comment of `DefaultModifier`
- the options listed in the comment of `string` in `dsl/types.rb` and, if `message:` gets a new argument, the comment of `Option::Base`

## A new type

It needs its classes in `TypeValidator::CLASSES`, a method in `dsl/types.rb`, a text `type.mismatch.<type>` in `config/locales/en.yml` and an entry in `spec/support/type_catalog.rb`. Without the entry the specs that go through all types do not load.

Then add what the new type makes incomplete:

- a file `spec/contract/types/<type>_spec.rb` with the shared examples `a type`
- the lists after `Allowed types:` in the expected errors of `options_spec.rb` and `containers_spec.rb` in `spec/definitions/`
- the table of types in `docs/attributes.md` and the list of types in the comment of `TypeValidator`

`cast:` does not know the new type, and a contract that uses both is an error. Whether to convert it is a separate decision. If it is needed, change `ALLOWED_CAST_TYPES`, `CONVERSIONS` and the comment in `cast_modifier.rb`, its specs, `castable` in `spec/definitions/options_spec.rb` and the table of conversions in `docs/options.md`.

## Errors

- All texts of errors are in `config/locales/en.yml`. There is no English text in a `raise` and no `default:` in `I18n.t`.
- Choose the class by who has to fix the problem: `Rejection` and its subclasses - the client, `Definition` - the author of the contract, `Execution` - the author of the application code.
- Wrong data in a request are a mistake of the client, in a response a bug of the application. An option therefore does not name the class: it calls `reject!` for data and `reject_declaration!` for a wrong declaration.
- Call code of the application, a service or a lambda, only through `Treaty::Boundary`. In an option `run` does it. Do not wrap calls of methods of a value, such as `==` and `to_s`: `Validation::Base#validate!` passes whatever they raise through the boundary.
- Raise `Execution` only with `Treaty::Boundary.break!` and pass it the rescued exception, in an option as `cause:` of `reject!`: an exception that is not passed does not become the `cause`, even inside `rescue`.
- Pass strings to `I18n.t`, not objects of the application: I18n calls whatever responds to `call`.

## Ask the maintainer first

Do not do this on your own, even if it looks like a cleanup:

- delete a test, a configuration file, a setting or a commented-out block
- change `.rubocop.yml`; correct the code instead
- change the version of the gem, run `bin/release` or publish anything
- raise a lower bound in `treaty.gemspec`
