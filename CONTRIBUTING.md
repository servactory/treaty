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

All of these versions in turn, up to the first one that fails:

```bash
for file in gemfiles/*.gemfile; do BUNDLE_GEMFILE=$file bundle install; done
bundle exec appraisal rspec
```

These files are generated from `Appraisals`. After a change there, generate them again and let RuboCop restore their format:

```bash
bundle exec appraisal generate
bundle exec rubocop -A gemfiles
```

## Write code and tests

Where to look in `lib/treaty/`:

- `action/` - contracts, their versions and the call of the service
- `entity/attribute/` - attributes and their options
- `entity/attribute/validation/` - the pass through the data: first it checks them, then it builds the result
- `controller/` - the method `treaty` of controllers
- `exceptions/` - the errors

Zeitwerk loads the files, so the name of a file gives the name of its constant: `cast_modifier.rb` defines `CastModifier`. Two names are special: `dsl` is `DSL`, and `version.rb` defines `Treaty::VERSION`.

A change of behavior comes with a test that fails without it. The test declares a small contract of its own, a new one in `spec/sandbox` is not needed:

```ruby
RSpec.describe "The format option" do # rubocop:disable RSpec/DescribeClass
  it "rejects an address without a domain" do
    contract = build_contract(request: proc { string :email, format: :email })

    expect(contract).to reject_request({ email: "ann" }).naming(:email)
  end
end
```

The first line disables `RSpec/DescribeClass` because the rule wants a file to describe one class, and these tests describe behavior that no single class stands for.

- `build_contract` makes a contract with one version. `contract.request(params)` returns what the service receives, and `contract.respond(data)` what the client gets. For several versions there is `define_treaty`, for an entity `define_entity`. They are described in `spec/support/contract_helper.rb`.
- `reject_request` and `reject_response` check that the data are rejected, `raise_declaration_error` checks the text of an error in a declaration, and `raise_with_status` the class, the HTTP status and the text of any error. Each has an example in its file in `spec/support/matchers/`.
- A test goes to the directory of its subject in `spec/`: `options/` has a file for each option, `contract/` is about types and nested data, `definitions/` about mistakes in a declaration, `entities/` about entities, `versions/` about declaring, choosing and deprecating versions, `execution/` about services, `inventory` and results, `info/` about `.info`, `requests/` about whole requests through a controller, and `treaty/` about single classes of the gem. The tests in `treaties/` and `controllers/` belong to the sandbox.
- Fix what RuboCop reports instead of changing `.rubocop.yml`. If a rule has to be disabled for a line, write only its name after `rubocop:disable`, and the reason, if it is not obvious, in a comment above.
- `spec/sandbox` is a Rails application for the tests. Its contracts cover unusual cases, and some of its code is wrong on purpose, so do not take it as an example of how to use Treaty. The examples are in [`docs/`](./docs).

## Write comments

A comment tells what the name and the signature do not. Ask of every line what the reader loses without it. If nothing, remove the line. If something, keep it, however many lines there are.

**Classes and methods**

- Every class and module has a description, internal ones too: what it is for and what is not obvious about it. Only a module that is nothing but a namespace can do without one.
- A class that is not for applications has `@api private` below its description, not in place of it. Put the tag on a class or a module only if nothing inside is for applications: YARD passes it on to what is inside. Otherwise tag single methods.
- Every public method has the tags that apply to it: `@param`, `@return`, `@yieldparam`, `@raise`. Treaty has no RBS signatures, so the types are written only here. Explain a parameter if the type is not enough. `@return [void]` means that the result is not to be used, and `@raise` names the condition, unless the description of the method makes it clear or the method only passes on the errors of what it calls. Methods made by `def_delegators` are described with `@!method`, and the members of a `Data` with `@attr_reader`.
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

- Every text is in [`config/locales/en.yml`](./config/locales/en.yml), and only there. The code has the key, written in full so that a search finds it. The only key put together in the code is `treaty.attributes.validators.type.mismatch.<type>`, in `type_validator.rb`.
- The class of the exception says who has to fix the problem, see [Errors](./docs/errors.md).
- A text about an attribute names its whole path: `post.tags[1]`, not `tags`.
- A text for the client does not contain the value that was sent or the text of an internal error. There are two exceptions: `in:` shows the value next to the allowed ones, and an unknown version is shown as it was sent.
- An error of a service or of a response begins with the contract and the version, because its backtrace does not lead to the contract: `Posts::ShowTreaty, version 1: …`. An error of `inventory` does without them: the mistake is in the service or in the controller, and the backtraces of the error and of its `cause` lead there.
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
