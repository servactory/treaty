# Contributing

Bug reports, ideas and pull requests are welcome. Everyone who takes part follows the [Code of Conduct](./CODE_OF_CONDUCT.md).

To ask a question or report a bug, open an [issue](https://github.com/servactory/treaty/issues).

## Get the code

[Fork the repository](https://github.com/servactory/treaty/fork), then clone your fork and create a branch:

```bash
git clone https://github.com/YOUR_USERNAME/treaty.git
cd treaty
git checkout -b my-change
bundle install
```

Use the version of Ruby from `.ruby-version`. The gem itself has to work on every version that `required_ruby_version` in `treaty.gemspec` allows, and CI checks them.

## Run the checks

All tests and RuboCop:

```bash
bundle exec rake
```

One file, examples with a certain text in the name, and what RuboCop can correct itself:

```bash
bundle exec rspec spec/options/cast_spec.rb
bundle exec rspec spec/options/cast_spec.rb -e "not a number"
bundle exec rubocop -a
```

These commands use the version of Rails from `Gemfile.lock`. CI also runs the tests on Rails 7.1, 7.2, 8.0 and 8.1. Each version has a file in `gemfiles/`:

```bash
BUNDLE_GEMFILE=gemfiles/rails_7.1.gemfile bundle install
BUNDLE_GEMFILE=gemfiles/rails_7.1.gemfile bundle exec rspec
```

These files are generated from `Appraisals`. After a change there, generate them again and let RuboCop restore their format:

```bash
bundle exec appraisal generate
bundle exec rubocop -A gemfiles
```

## Write code and tests

- A change of behavior comes with a test that fails without it.
- Fix what RuboCop reports instead of changing `.rubocop.yml`. If a rule has to be disabled for a line, write only its name after `rubocop:disable`, and the reason, if it is not obvious, in a comment above.
- `spec/sandbox` is a Rails application for the tests. Its contracts cover unusual cases, and some of its code is wrong on purpose, so do not take it as an example of how to use Treaty. The examples are in [`docs/`](./docs).

## Write comments

A comment tells what the name and the signature do not. Ask of every line what the reader loses without it. If nothing, remove the line. If something, keep it, however many lines there are.

**Classes and methods**

- Every class and module has a description, internal ones too: what it is for and what is not obvious about it. Only a module that is nothing but a namespace has none.
- A class that is not for applications has `@api private` below its description, not in place of it. Put the tag on a class or a method, not on a module with public methods inside: YARD passes it on to everything in the module.
- Every public method has the tags that apply to it: `@param`, `@return`, `@yieldparam`, `@raise`. Treaty has no RBS signatures, so the types are written only here. Explain a parameter if the type is not enough. `@return [void]` means that the result is not to be used, and `@raise` names the condition. Methods made by `delegate` are described with `@!method`, and the members of a `Data` with `@attr_reader`.
- What an application uses has an `@example` of its usual use. A second example shows a different case.
- The class of an option is written for the author of a contract: what the option does with a value, with `nil` and with `""`, which values it accepts, what its lambda receives and what happens when the lambda fails. What all options share is described once, in `Option::Base`, and what all types share at the method `string`.
- An exception says who raises it and when, how to fix the cause, and shows an example with the text of the error. If it is easy to confuse with another one, it names that one too.

**Inside a method** a comment gives a reason or a warning: why this way, why in this order, what looks redundant and is not, which defect of another library is worked around. It stands above the line it explains.

**In tests** the name and the data of an example explain it. A comment says where a value that is not obvious comes from, or why an example is skipped. In `spec/sandbox` it marks code that is wrong or unusual on purpose.

**In configuration files** leave the comments and the commented-out blocks as they are.

**Everywhere**

- Check every statement against the code and run every example. Do not write a reason you cannot confirm.
- Before you remove or rewrite a comment, find what is true and useful in it, and keep that.
- Do not retell the code, praise it, tell its history or list who calls it. No headings, tables or separator lines. A list is fine when the reader picks a value from it.
- The only marker is `TODO`, with an action and a condition that can be checked: `TODO: Remove this method when required_ruby_version reaches 4.0.`
- Write in English, in the present tense, in full sentences, with ASCII characters only and up to 120 in a line. Code goes in backticks, a class or a method in `{…}`, which YARD turns into a link.

Two commands find what is missing in `lib`: classes without a description and public methods without `@return`. Whether a comment is true and useful, only a reader can tell. The second command needs `gem install yard`:

```bash
bundle exec rubocop --only Style/Documentation lib
ruby -ryard -e 'YARD.parse("lib/**/*.rb"); puts YARD::Registry.all(:method).select { |m| m.visibility == :public && m.name != :initialize && !m.has_tag?(:return) }.map(&:path)'
```

## Write error texts

- Every text is in [`config/locales/en.yml`](./config/locales/en.yml), and only there. The code has the key, written in full so that a search finds it.
- The class of the exception says who has to fix the problem, see [Errors](./docs/errors.md).
- A text about an attribute names its whole path: `post.tags[1]`, not `tags`.
- A text for the client does not contain the value that was sent or the text of an internal error. There are two exceptions: `in:` shows the value next to the allowed ones, and an unknown version is shown by its number.
- An error of a service or of a response begins with the contract and the version, because its backtrace does not lead to the contract: `Posts::ShowTreaty, version 1: …`.
- Build a new text like the ones around it: `Attribute '…' must be …`, `Option '…' for attribute '…' must be …`, `Got: …`.
- Applications translate the texts. Renaming a key or a name in `%{…}` breaks their translations, so it is a breaking change.

## Write documentation

- If you change behavior, correct `docs/` and `README.md` in the same pull request.
- Each subject is described in one file. The [README](./README.md#-documentation) lists the files. Elsewhere, link to the description instead of repeating it.
- Describe what the gem does, not what it did before. Treaty has no changelog and no migration notes: breaking changes are listed in the pull request.
- Run every example before you publish it, and show what comes out. The tests do not run the examples.
- Do not advertise, and leave out a sentence that the reader would not miss.

## Send a pull request

A commit message says what changes and why.

Push the branch to your fork and open a pull request to `main`. In the description:

- say what changes and why, and link the issue if there is one
- list every breaking change: what stops working and what to write instead. This is the only place where users learn about it.

A pull request has one label, and the notes of a release are grouped by it. The labels are in [`.github/release.yml`](./.github/release.yml): a change that breaks something has `breaking-change`, whatever else it does. If you cannot set a label, name it in the description.
