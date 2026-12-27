# frozen_string_literal: true

RSpec.describe Treaty::Boundary do
  let(:log) { StringIO.new }
  let(:reports) { [] }
  let(:subscriber) do
    reports = self.reports

    Class.new do
      define_method(:report) { |error, handled:, **| reports << { error:, handled: } }
    end.new
  end

  let(:message) do
    lambda do |exception:, **|
      I18n.t("treaty.execution.service_error", treaty: "Posts::ShowTreaty", version: "2", exception:)
    end
  end

  before do
    logger = Logger.new(log, formatter: ->(severity, _time, _program, text) { "#{severity} #{text}\n" })
    allow(Rails).to receive(:logger).and_return(logger)
    Rails.error.subscribe(subscriber)
  end

  after { Rails.error.unsubscribe(subscriber) }

  def run(refusal: true, refuse: nil, &)
    described_class.call(message, refusal:, refuse:, &)
  end

  def outcome(...)
    run(...)
    nil
  rescue StandardError => e
    e
  end

  def fail_service(&block)
    Class.new(ApplicationService::Base) do
      make :run
      define_method(:run, &block)
      private :run
    end
  end

  def wrap_service(&block)
    Class.new(ApplicationService::Base) do
      stage do
        wrap_in ->(methods:, **) { methods.call }
        make :run
      end

      define_method(:run, &block)
      private :run
    end
  end

  def define_error(name, parent = StandardError)
    stub_const(name, Class.new(parent))
  end

  def fail_after(text)
    yield
  rescue StandardError
    raise text
  end

  it "returns what the block returns" do
    expect(run { { id: "1" } }).to eq(id: "1")
  end

  it "does not ask for the message if nothing fails" do
    expect(described_class.call(->(**) { raise "not expected" }) { :ok }).to eq(:ok)
  end

  shared_examples "a silent outcome" do
    it "writes nothing to the log and reports nothing", :aggregate_failures do
      result

      expect(log.string).to eq("")
      expect(reports).to be_empty
    end
  end

  describe "a refusal of the service" do
    describe "fail! of Servactory" do
      let(:service) { fail_service { fail!(:conflict, message: "Sold out", meta: { id: 1 }) } }

      context "when a refusal is possible" do
        subject(:result) { outcome { service.call! } }

        it "is a Failure with the same text", :aggregate_failures do
          expect(result).to be_an_instance_of(Treaty::Exceptions::Failure) & have_attributes(message: "Sold out")
          expect(result.cause).to be_a(Servactory::Exceptions::Failure) & have_attributes(type: :conflict)
        end

        it_behaves_like "a silent outcome"

        { "bytes of UTF-8" => ["Продано".b, "Продано"], "a broken byte" => ["Sold\xFF", "Sold\uFFFD"] }
          .each do |title, (sent, text)|
          it "has a text that JSON can carry if the service sent #{title}", :aggregate_failures do
            message = outcome { fail_service { fail!(message: sent) }.call! }.message

            expect(message).to eq(text)
            expect(message.to_json).to eq(text.to_json)
          end
        end
      end

      context "when the service has already answered" do
        subject(:result) { outcome(refusal: false) { service.call! } }

        it "is an Execution without a cause" do
          expect(result).to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(
            message: be_message_with_place(
              "Posts::ShowTreaty, version 2: Service raised ApplicationService::Exceptions::Failure (Sold out)",
              ApplicationService::Base.instance_method(:fail!).source_location.first
            ),
            cause: nil
          )
        end

        it_behaves_like "a silent outcome"
      end
    end

    describe "a Failure raised by hand" do
      let(:failure) { Treaty::Exceptions::Failure.new("Sold out") }

      context "when a refusal is possible" do
        subject(:result) { outcome { raise failure } }

        it "passes through" do
          expect(result).to equal(failure)
        end

        it_behaves_like "a silent outcome"
      end

      context "when the service has already answered" do
        subject(:result) { outcome(refusal: false) { raise failure } }

        it "is an Execution without a cause" do
          expect(result).to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(
            message: be_message_with_place(
              "Posts::ShowTreaty, version 2: Service raised Treaty::Exceptions::Failure (Sold out)", __FILE__
            ),
            cause: nil
          )
        end

        it_behaves_like "a silent outcome"

        it "is an Execution without a cause for a subclass that has no status" do
          conflict = define_error("Conflict", Treaty::Exceptions::Failure).new("Already paid")

          expect(outcome(refusal: false) { raise conflict })
            .to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(
              message: be_message_with_place(
                "Posts::ShowTreaty, version 2: Service raised Conflict (Already paid)", __FILE__
              ),
              cause: nil
            )
        end
      end

      it "passes through as a subclass, even of an exception that a nested contract raises" do
        quota = define_error("QuotaExceeded", Treaty::Exceptions::Deprecated).new("No more posts today")

        expect(outcome { raise quota }).to equal(quota)
      end
    end

    it "passes a Rejection of a nested contract through with its cause" do
      missing = ActiveRecord::RecordNotFound.new("Couldn't find Post")
      nested = outcome { run { raise missing } }

      expect(nested).to be_an_instance_of(Treaty::Exceptions::Rejection) & have_attributes(cause: missing)
    end
  end

  describe "an exception with a status in Rails" do
    let(:missing) { ActiveRecord::RecordNotFound.new("Couldn't find Post with 'id'=7") }

    context "when a refusal is possible" do
      subject(:result) { outcome { raise missing } }

      it "is a Rejection with that status", :aggregate_failures do
        expect(result).to be_an_instance_of(Treaty::Exceptions::Rejection) & have_attributes(
          message: "Request rejected: Not Found",
          cause: missing
        )
        expect(result.status).to eq(404)
      end

      it "writes the reason and the place to the log and reports nothing", :aggregate_failures do
        result

        expect(log.string).to match(
          /\AINFO\ Posts::ShowTreaty,\ version\ 2:\ Service\ raised\ ActiveRecord::RecordNotFound
          \ \(Couldn't\ find\ Post\ with\ 'id'=7\),\ #{Regexp.escape(__FILE__)}:\d+:in\ [^\n]+\n\z/x
        )
        expect(reports).to be_empty
      end
    end

    context "when the service has already answered" do
      subject(:result) { outcome(refusal: false) { raise missing } }

      it "is an Execution without a cause that keeps the backtrace", :aggregate_failures do
        expect(result).to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(
          message: be_message_with_place(
            "Posts::ShowTreaty, version 2: Service raised ActiveRecord::RecordNotFound " \
            "(Couldn't find Post with 'id'=7)",
            __FILE__
          ),
          cause: nil
        )
        expect(result.backtrace).to eq(missing.backtrace)
      end

      it_behaves_like "a silent outcome"
    end

    it "shows the line of the application in the log rather than the one of a library" do
      missing.set_backtrace(["/gems/core.rb:1:in 'find'", "#{Rails.root}/app/services/show.rb:7:in 'call'"])

      outcome { raise missing }

      expect(log.string).to end_with("(Couldn't find Post with 'id'=7), app/services/show.rb:7:in 'call'\n")
    end

    it "names in the log what the exception was caused by" do
      outcome do
        raise "No connection"
      rescue RuntimeError
        raise missing
      end

      expect(log.string).to include(
        "raised ActiveRecord::RecordNotFound (Couldn't find Post with 'id'=7) <- RuntimeError (No connection), "
      )
    end

    it "shows the line that failed if several lines belong to the application" do
      missing.set_backtrace(
        [
          "/gems/core.rb:1:in 'find'",
          "#{Rails.root}/app/models/post.rb:3:in 'load'",
          "#{Rails.root}/app/services/show.rb:7:in 'call'"
        ]
      )

      expect(outcome(refusal: false) { raise missing }.message)
        .to end_with("(Couldn't find Post with 'id'=7), app/models/post.rb:3:in 'load'")
    end

    it "shows the same line at the end of the message of an Execution" do
      missing.set_backtrace(["/gems/core.rb:1:in 'find'", "#{Rails.root}/app/services/show.rb:7:in 'call'"])

      expect(outcome(refusal: false) { raise missing }.message)
        .to end_with("(Couldn't find Post with 'id'=7), app/services/show.rb:7:in 'call'")
    end

    it "shows the first line of all if none belongs to the application" do
      missing.set_backtrace(["/gems/core.rb:1:in 'find'", "/gems/record.rb:2:in 'load'"])

      expect(outcome(refusal: false) { raise missing }.message)
        .to end_with("(Couldn't find Post with 'id'=7), /gems/core.rb:1:in 'find'")
    end

    it "does not show a line of Ruby itself" do
      missing.set_backtrace(["<internal:kernel>:309:in 'Integer'", "/gems/core.rb:1:in 'find'"])

      expect(outcome(refusal: false) { raise missing }.message)
        .to end_with("(Couldn't find Post with 'id'=7), /gems/core.rb:1:in 'find'")
    end

    it "does not show a line of Ruby itself if the cleaner keeps every line, as with BACKTRACE=1" do
      allow(Rails).to receive(:backtrace_cleaner).and_return(ActiveSupport::BacktraceCleaner.new.tap(&:remove_silencers!))
      missing.set_backtrace(["<internal:kernel>:309:in 'Integer'", "/gems/core.rb:1:in 'find'"])

      expect(outcome(refusal: false) { raise missing }.message)
        .to end_with("(Couldn't find Post with 'id'=7), /gems/core.rb:1:in 'find'")
    end

    it "shows a line with broken bytes" do
      missing.set_backtrace(["/gems/\xFF.rb:1:in 'find'"])

      expect(outcome(refusal: false) { raise missing }.message)
        .to end_with("(Couldn't find Post with 'id'=7), /gems/\uFFFD.rb:1:in 'find'")
    end

    it "does not show a line of Treaty" do
      treaty = File.expand_path("lib/treaty", Treaty::Engine.root)
      missing.set_backtrace(["#{treaty}/text.rb:1:in 'utf8'", "/gems/core.rb:1:in 'find'"])

      expect(outcome(refusal: false) { raise missing }.message)
        .to end_with("(Couldn't find Post with 'id'=7), /gems/core.rb:1:in 'find'")
    end

    describe "called by code of the application" do
      let(:text) { "Posts::ShowTreaty, version 2: Service raised RuntimeError (No connection)" }
      let(:around) do
        # The backtrace has to show a line of the application.
        eval("->(&action) { action.call }", binding, Rails.root.join("app/around.rb").to_s, 5) # rubocop:disable Style/EvalWithLocation
      end

      it "shows the line that failed, not the one that led to the contract" do
        expect(around.call { outcome { raise "No connection" } }.message).to be_message_with_place(text, __FILE__)
      end

      it "shows the line that failed in the log about a refusal too" do
        around.call { outcome { raise missing } }

        expect(log.string.chomp).to be_message_with_place(
          "INFO Posts::ShowTreaty, version 2: Service raised ActiveRecord::RecordNotFound (#{missing.message})",
          __FILE__
        )
      end

      it "shows a line of the application between the contract and the code that failed" do
        around = self.around

        expect(outcome { around.call { raise "No connection" } }.message)
          .to match(%r{\A#{Regexp.escape(text)}, app/around\.rb:5:in [^\n]+\z})
      end

      it "shows a line of the application from a stack that differs from the current one only at its start" do
        result = around.call do
          outcome(refusal: false) do
            missing.set_backtrace(["/gems/core.rb:1:in 'find'", *caller(0)[0...-1], "/gems/thread.rb:1:in 'start'"])
            raise missing
          end
        end

        expect(result.message).to match(%r{\(Couldn't find Post with 'id'=7\), app/around\.rb:5:in [^\n]+\z})
      end
    end

    it "shows the line of an exception from another thread" do
      thread = Thread.new { raise missing }
      thread.report_on_exception = false

      expect(outcome(refusal: false) { thread.value }.message).to be_message_with_place(
        "Posts::ShowTreaty, version 2: Service raised ActiveRecord::RecordNotFound (#{missing.message})", __FILE__
      )
    end

    it "ends with the text of an exception that was never raised" do
      expect { described_class.break!(missing, &message) }.to raise_error(
        Treaty::Exceptions::Execution,
        "Posts::ShowTreaty, version 2: Service raised ActiveRecord::RecordNotFound (Couldn't find Post with 'id'=7)"
      )
    end

    it "adds the exception to a text that does not name it" do
      result = begin
        described_class.call(->(**) { "Computed failed for attribute 'author'" }, refusal: false) { raise missing }
      rescue Treaty::Exceptions::Execution => e
        e
      end

      expect(result.message).to be_message_with_place(
        "Computed failed for attribute 'author'. ActiveRecord::RecordNotFound (Couldn't find Post with 'id'=7)",
        __FILE__
      )
    end

    it "adds the exception to a text that names only its class" do
      expect { described_class.break!(missing) { "Nobody expected ActiveRecord::RecordNotFound" } }.to raise_error(
        Treaty::Exceptions::Execution,
        "Nobody expected ActiveRecord::RecordNotFound. " \
        "ActiveRecord::RecordNotFound (Couldn't find Post with 'id'=7)"
      )
    end

    {
      "Cannot compute the price" => "Cannot compute the price. ",
      "Cannot compute the price." => "Cannot compute the price. ",
      "Cannot compute the price!" => "Cannot compute the price! ",
      "Is there a price?" => "Is there a price? ",
      "Cannot compute the price:" => "Cannot compute the price: ",
      "Cannot compute the price…" => "Cannot compute the price… "
    }.each do |text, start|
      it "adds the exception as a new sentence after #{text.inspect}" do
        expect { described_class.break!(missing) { text } }.to raise_error(
          Treaty::Exceptions::Execution,
          "#{start}ActiveRecord::RecordNotFound (Couldn't find Post with 'id'=7)"
        )
      end
    end

    it "is found by the status the application gave it" do
      define_error("OutOfStock")
      statuses = ActionDispatch::ExceptionWrapper.rescue_responses
      statuses["OutOfStock"] = 404

      expect(outcome { raise OutOfStock }).to be_an_instance_of(Treaty::Exceptions::Rejection) & have_attributes(
        message: "Request rejected: Not Found",
        status: 404
      )
    ensure
      statuses.delete("OutOfStock")
    end
  end

  describe "a request rejected by a nested contract" do
    let(:contract) { build_contract(request: proc { string :title, :required }) }
    let(:text) { "Attribute 'title' is required but was not provided or is empty" }

    [true, false].each do |refusal|
      context "with refusal: #{refusal}" do
        subject(:result) { outcome(refusal:) { contract.call } }

        it "is an Execution without a cause" do
          expect(result).to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(
            message: be_message_with_place(
              "Posts::ShowTreaty, version 2: Service raised Treaty::Exceptions::Validation (#{text})",
              "spec/support/contract_helper.rb"
            ),
            cause: nil
          )
        end

        it_behaves_like "a silent outcome"

        it "is an Execution for a version that cannot be used" do
          errors = [
            Treaty::Exceptions::SpecifiedVersionNotFound,
            Treaty::Exceptions::VersionNotFound,
            Treaty::Exceptions::Deprecated
          ]

          expect(errors.map { |error| outcome(refusal:) { raise error, "No version" } })
            .to all(be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(cause: nil))
        end
      end
    end
  end

  describe "any other StandardError" do
    let(:error) { KeyError.new("key not found: :secret") }

    [true, false].each do |refusal|
      context "with refusal: #{refusal}" do
        subject(:result) { outcome(refusal:) { raise error } }

        it "is an Execution that names the error and keeps it in cause", :aggregate_failures do
          expect(result).to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(
            message: be_message_with_place(
              "Posts::ShowTreaty, version 2: Service raised KeyError (key not found: :secret)", __FILE__
            ),
            cause: error
          )
          expect(result.backtrace.first).to include("/lib/treaty/boundary.rb:")
          expect(result.backtrace_locations).not_to be_empty
        end

        it_behaves_like "a silent outcome"

        it "has no cause if the error itself was caused by one with a status" do
          result = outcome(refusal:) do
            raise ActiveRecord::RecordNotFound, "No post"
          rescue ActiveRecord::RecordNotFound
            raise error
          end

          expect(result).to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(
            message: be_message_with_place(
              "Posts::ShowTreaty, version 2: Service raised KeyError (key not found: :secret) <- " \
              "ActiveRecord::RecordNotFound (No post)",
              __FILE__
            ),
            cause: nil
          )
        end

        it "has no cause if an exception with a status is deeper in the chain" do
          result = outcome(refusal:) do
            raise ActiveRecord::RecordNotFound, "No post"
          rescue ActiveRecord::RecordNotFound
            begin
              raise "No connection"
            rescue RuntimeError
              raise error
            end
          end

          expect(result).to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(
            message: be_message_with_place(
              "Posts::ShowTreaty, version 2: Service raised KeyError (key not found: :secret) <- " \
              "RuntimeError (No connection) <- ActiveRecord::RecordNotFound (No post)",
              __FILE__
            ),
            cause: nil
          )
        end

        it "keeps the error in cause if it was caused by a breakdown of a nested contract" do
          result = outcome(refusal:) do
            raise Treaty::Exceptions::Execution, "Broken"
          rescue Treaty::Exceptions::Execution
            raise error
          end

          expect(result).to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(cause: error)
        end

        it "passes an Execution and a Definition through", :aggregate_failures do
          [Treaty::Exceptions::Execution, Treaty::Exceptions::Definition].each do |exception|
            error = exception.new("Broken")

            expect(outcome(refusal:) { raise error }).to equal(error)
          end
        end
      end
    end

    {
      "an exception with a status" => -> { raise ActiveRecord::RecordNotFound, "No post" },
      "fail! of Servactory" => -> { fail_service { fail!(message: "Sold out") }.call! },
      "a Failure whose class has no status" =>
        -> { raise define_error("Conflict", Treaty::Exceptions::Failure), "Already paid" }
    }.each do |title, refuse|
      it "has no cause if #{title} is at the end of a long chain" do
        result = outcome(refusal: false) do
          fail_after("No price") { fail_after("No rate") { fail_after("No connection") { instance_exec(&refuse) } } }
        end

        expect(result).to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(cause: nil)
      end
    end

    it "becomes a Definition with the error in cause if the declaration is wrong" do
      expect { described_class.break!(error, as: Treaty::Exceptions::Definition) { "Wrong default" } }.to raise_error(
        an_instance_of(Treaty::Exceptions::Definition) &
          having_attributes(message: "Wrong default. KeyError (key not found: :secret)", cause: error)
      )
    end

    it "names both errors if one was raised from another with the same class and text" do
      result = outcome do
        raise "No connection"
      rescue RuntimeError => e
        raise e.message
      end

      expect(result.message).to be_message_with_place(
        "Posts::ShowTreaty, version 2: Service raised RuntimeError (No connection) <- RuntimeError (No connection)",
        __FILE__
      )
    end

    it "gives the text of the error to the message", :aggregate_failures do
      message = ->(exception:, error:) { "#{exception} | #{error}" }

      expect { described_class.call(message) { raise error } }
        .to raise_error(Treaty::Exceptions::Execution) { |execution|
          expect(execution.message)
            .to be_message_with_place("KeyError (key not found: :secret) | key not found: :secret", __FILE__)
        }
    end
  end

  describe "an exception that is not a StandardError" do
    [true, false].each do |refusal|
      [NotImplementedError, SyntaxError, SystemExit].each do |exception|
        it "lets #{exception} through with refusal: #{refusal}", :aggregate_failures do
          error = exception.new

          expect { run(refusal:) { raise error } }.to raise_error(exception) { |raised| expect(raised).to equal(error) }
          expect(log.string).to eq("")
          expect(reports).to be_empty
        end
      end
    end
  end

  describe "fail! that Servactory made of another exception" do
    it "is judged by the original exception inside wrap_in", :aggregate_failures do
      broken = wrap_service { raise KeyError, "key not found: :secret" }
      missing = wrap_service { raise ActiveRecord::RecordNotFound, "Couldn't find Post" }

      expect(outcome { broken.call! }).to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(
        message: be_message_with_place(
          "Posts::ShowTreaty, version 2: Service raised KeyError (key not found: :secret)", __FILE__
        ),
        cause: a_kind_of(KeyError)
      )
      expect(outcome { missing.call! }).to be_an_instance_of(Treaty::Exceptions::Rejection) & have_attributes(
        message: "Request rejected: Not Found",
        cause: a_kind_of(ActiveRecord::RecordNotFound)
      )
    end

    it "stays a Failure if fail! was called inside wrap_in", :aggregate_failures do
      service = wrap_service { fail!(message: "Sold out") }
      by_hand = wrap_service { raise Treaty::Exceptions::Failure, "Sold out" }

      expect([outcome { service.call! }, outcome { by_hand.call! }])
        .to all(be_an_instance_of(Treaty::Exceptions::Failure) & have_attributes(message: "Sold out"))
    end

    it "keeps in cause the fail! that the service called, not the one around it" do
      service = wrap_service { fail!(:conflict, message: "Sold out", meta: { id: 1 }) }

      expect(outcome { service.call! }.cause).to have_attributes(type: :conflict, meta: { id: 1 })
    end

    it "is an Execution for a nested contract inside wrap_in" do
      contract = build_contract(request: proc { string :title, :required })
      service = wrap_service { contract.call }

      expect(outcome { service.call! })
        .to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(cause: nil)
    end

    it "is judged by the original exception if fail_on! kept its text" do
      service = fail_service { raise ActiveRecord::RecordNotFound, "Couldn't find Post" }
      service.class_eval { fail_on! ActiveRecord::RecordNotFound }

      expect(outcome { service.call! })
        .to be_an_instance_of(Treaty::Exceptions::Rejection) & have_attributes(status: 404)
    end

    it "is a Failure if fail_on! gave it a text" do
      service = fail_service { raise ActiveRecord::RecordNotFound, "Couldn't find Post" }
      service.class_eval { fail_on!(ActiveRecord::RecordNotFound) { |exception:| "No post: #{exception.class}" } }

      expect(outcome { service.call! }).to be_an_instance_of(Treaty::Exceptions::Failure) & have_attributes(
        message: "No post: ActiveRecord::RecordNotFound"
      )
    end

    it "is an Execution for a misspelled output of a result" do
      service = Class.new(ApplicationService::Base) do
        output :post, type: String
        make :assign_post
        define_method(:assign_post) { outputs.post = "Post" }
      end

      expect(outcome { service.call!.psot }).to be_an_instance_of(Treaty::Exceptions::Execution) & have_attributes(
        message: be_message_with_place(
          "Posts::ShowTreaty, version 2: Service raised " \
          "NoMethodError (undefined method 'psot' for an instance of ApplicationService::Result)",
          %r{/lib/servactory/result\.rb\z}
        ),
        cause: a_kind_of(NoMethodError)
      )
    end

    it "is a Failure if the service wrote something else in meta" do
      service = fail_service { fail!(message: "Sold out", meta: "none") }

      expect(outcome { service.call! }).to be_an_instance_of(Treaty::Exceptions::Failure)
    end
  end

  describe "refuse" do
    let(:asked) { [] }
    let(:refuse) do
      lambda do |error, status|
        asked << [error.class, status]
        "Enter another title"
      end
    end

    it "turns an exception into a Validation with its text", :aggregate_failures do
      result = outcome(refuse:) { raise KeyError, "key not found: :secret" }

      expect(result).to be_an_instance_of(Treaty::Exceptions::Validation) & have_attributes(
        message: "Enter another title",
        cause: a_kind_of(KeyError)
      )
      expect(asked).to eq([[KeyError, false]])
      expect(log.string).to start_with(
        "INFO Posts::ShowTreaty, version 2: Service raised KeyError (key not found: :secret), #{__FILE__}:"
      )
      expect(log.string.lines.size).to eq(1)
      expect(reports).to be_empty
    end

    it "is told that the exception has a status in Rails", :aggregate_failures do
      expect(outcome(refuse:) { raise ActiveRecord::RecordNotFound }).to be_an_instance_of(Treaty::Exceptions::Validation)
      expect(asked).to eq([[ActiveRecord::RecordNotFound, true]])
    end

    it "is told that a request rejected by a nested contract has no status", :aggregate_failures do
      result = outcome(refuse:) { raise Treaty::Exceptions::Validation, "Nested" }

      expect(result).to have_attributes(message: "Enter another title", cause: have_attributes(message: "Nested"))
      expect(asked).to eq([[Treaty::Exceptions::Validation, false]])
    end

    it "changes nothing if it returns nil", :aggregate_failures do
      refuse = ->(_error, _status) {}

      expect(outcome(refuse:) { raise KeyError }).to be_an_instance_of(Treaty::Exceptions::Execution)
      expect(outcome(refuse:) { raise ActiveRecord::RecordNotFound })
        .to be_an_instance_of(Treaty::Exceptions::Rejection)
    end

    it "is not asked about a refusal of the service", :aggregate_failures do
      service = fail_service { fail!(message: "Sold out") }

      expect(outcome(refuse:) { service.call! }).to be_an_instance_of(Treaty::Exceptions::Failure)
      expect(asked).to be_empty
    end

    it "is not asked once the service has answered", :aggregate_failures do
      expect(outcome(refusal: false, refuse:) { raise KeyError }).to be_an_instance_of(Treaty::Exceptions::Execution)
      expect(asked).to be_empty
    end
  end

  describe ".report" do
    it "writes one error to the log and reports it as handled", :aggregate_failures do
      error = outcome { raise Treaty::Exceptions::Failure, "No text" }

      described_class.report("Message of 'title' failed", error)

      expect(log.string).to start_with(
        "ERROR Message of 'title' failed. Treaty::Exceptions::Failure (No text), #{__FILE__}:"
      )
      expect(log.string.lines.size).to eq(1)
      expect(reports).to eq([{ error:, handled: true }])
    end
  end
end
