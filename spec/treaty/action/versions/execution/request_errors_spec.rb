# frozen_string_literal: true

RSpec.describe Treaty::Action::Versions::Execution::Request do
  describe "an error of a service" do
    def raise_definition(message)
      raise_with_status(Treaty::Exceptions::Definition, 500, message)
    end

    def raise_execution(message)
      raise_with_status(Treaty::Exceptions::Execution, 500, message)
    end

    def raise_service_error(error, message = a_kind_of(String), raised_in:)
      raise_error(Treaty::Exceptions::Execution) do |execution|
        cause = execution.cause

        expect(cause).to be_an_instance_of(error) & have_attributes(message:)
        expect(execution.message)
          .to be_message_with_place("TestTreaty, version 1: Service raised #{error} (#{cause.message})", raised_in)
      end
    end

    def call(*executor, **)
      define_treaty_with_executor(*executor).call!(version: "1", params: {}, **)
    end

    describe "of Servactory" do
      {
        Input: proc { input :limit, type: Integer },
        Internal: proc do
          internal :limit, type: Integer
          define_method(:call) { internals.limit = "ten" }
        end,
        Output: proc do
          output :data, type: Hash
          define_method(:call) { outputs.data = "text" }
        end
      }.each do |error_name, body|
        {
          Servactory::Base => Servactory::Exceptions.const_get(error_name),
          ApplicationService::Base => ApplicationService::Exceptions.const_get(error_name)
        }.each do |base, error_class|
          it "becomes Execution with #{error_class} in cause" do
            service = Class.new(base, &body)

            expect { call(service) }.to raise_service_error(error_class, raised_in: %r{/lib/servactory/})
          end
        end
      end

      it "is Failure with the text of fail!, its type and meta are in cause" do
        service = Class.new(ApplicationService::Base) do
          define_method(:call) { fail!(:sold_out, message: "Sold out", meta: { left: 0 }) }
        end

        expect { call(service) }.to raise_error(
          an_instance_of(Treaty::Exceptions::Failure).and(
            having_attributes(
              message: "Sold out", status: 422, cause: having_attributes(type: :sold_out, meta: { left: 0 })
            )
          )
        )
      end
    end

    # What stands in the contract and in the controller if `body` fails in this place, and how its breakdown is called.
    places = ExecutorCatalog.names.flat_map do |kind|
      title = ExecutorCatalog.fetch(kind).title

      [
        [title, "TestTreaty, version 1: Service raised", ->(body) { [ExecutorCatalog.build(kind) { body.call }, nil] }],
        [
          "a source of provide that #{title} reads", "Inventory item 'posts' raised",
          ->(body) { [ExecutorCatalog.build(kind) { |_params, inventory| inventory.posts }, body] }
        ]
      ]
    end

    places.each do |title, breakdown, build|
      describe "raised by #{title}" do
        define_method(:fail_with) do |&body|
          service, source = build.call(body)
          inventory = build_inventory { provide :posts, from: -> { source.call } } if source

          call(service, inventory:)
        end

        it "is Execution with the original error in cause" do
          expect { fail_with { raise "No connection" } }
            .to raise_execution("#{breakdown} RuntimeError (No connection)")
            .caused_by(RuntimeError, "No connection").raised_in(__FILE__)
        end

        it "is Execution if a method does not exist" do
          text = "undefined local variable or method 'load_posts' for an instance of Object"

          expect { fail_with { Object.new.instance_eval { load_posts } } }.to raise_error(
            an_instance_of(Treaty::Exceptions::Execution).and(
              having_attributes(
                message: be_message_with_place("#{breakdown} NameError (#{text})", __FILE__),
                cause: an_instance_of(NameError)
              )
            )
          )
        end

        it "is Rejection with the status of the error in Rails" do
          expect { fail_with { raise ActiveRecord::RecordNotFound, "Couldn't find Post" } }
            .to raise_with_status(Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found")
            .caused_by(ActiveRecord::RecordNotFound, "Couldn't find Post")
        end

        it "is Failure with its text if the code refuses" do
          expect { fail_with { raise Treaty::Exceptions::Failure, "Sold out" } }
            .to raise_with_status(Treaty::Exceptions::Failure, 422, "Sold out").without_cause
        end

        it "is Execution without a cause if a nested contract rejects its request" do
          nested = build_contract(request: proc { string :title }, name: "NestedTreaty")
          text = "Attribute 'title' is required but was not provided or is empty"

          expect { fail_with { nested.call } }
            .to raise_execution("#{breakdown} Treaty::Exceptions::Validation (#{text})")
            .without_cause.raised_in("spec/support/contract_helper.rb")
        end
      end
    end

    it "is Execution without a cause that names the whole chain if an exception with a status has led to it" do
      stub_const("SyncError", Class.new(StandardError))
      service = lambda do |**|
        raise ActiveRecord::RecordNotFound, "No calendar"
      rescue ActiveRecord::RecordNotFound
        raise SyncError, "closed"
      end

      expect { call(service) }.to raise_execution(
        "TestTreaty, version 1: Service raised SyncError (closed) <- ActiveRecord::RecordNotFound (No calendar)"
      ).without_cause.raised_in(__FILE__)
    end

    it "names the whole chain in a language that has no texts of Treaty" do
      service = lambda do |**|
        raise ActiveRecord::RecordNotFound, "No calendar"
      rescue ActiveRecord::RecordNotFound
        raise "closed"
      end

      expect { I18n.with_locale(:de) { call(service) } }.to raise_execution(
        "Translation missing: de.treaty.execution.service_error. " \
        "RuntimeError (closed) <- ActiveRecord::RecordNotFound (No calendar)"
      ).without_cause.raised_in(__FILE__)
    end

    it "is Execution if the controller has no method for provide" do
      service = ExecutorCatalog.build(:class) { |_params, inventory| inventory.posts }

      expect { call(service, context: Object.new, inventory: build_inventory { provide :posts }) }.to raise_error(
        an_instance_of(Treaty::Exceptions::Execution).and(
          having_attributes(
            message: /\AInventory\ item\ 'posts'\ raised\ NoMethodError
                      \ \(undefined\ method\ [`']posts'\ for\ an\ instance\ of\ Object\)\z/x,
            cause: an_instance_of(NoMethodError)
          )
        )
      )
    end

    describe "that does not exist" do
      [
        "Posts::MissingService", :"Posts::MissingService", "MissingService", "posts-create", "1", "missing_service"
      ].each do |name|
        it "is Definition for #{name.inspect}" do
          expect { call(name) }
            .to raise_definition("TestTreaty, version 1: Executor class `#{name}` not found").without_cause
        end
      end

      it "is Definition with the name of the class for a path" do
        expect { call("posts/v9/missing_service") }
          .to raise_definition("TestTreaty, version 1: Executor class `Posts::V9::MissingService` not found")
          .without_cause
      end
    end

    describe "whose name belongs to something else" do
      it "is Definition with its name and its class, also if it responds to call", :aggregate_failures do
        caller = stub_const("Caller", Class.new { def call(params:) = params })
        stub_const("Posts::CALLABLE", caller.new)

        expect { call("Posts::CALLABLE") }.to raise_definition(
          "TestTreaty, version 1: Executor `Posts::CALLABLE` must be a Proc, Class or Module, got: Caller"
        ).without_cause
        expect { call(:RUBY_VERSION) }.to raise_definition(
          "TestTreaty, version 1: Executor `RUBY_VERSION` must be a Proc, Class or Module, got: String"
        ).without_cause
      end
    end

    it "does not call a contract or a class that responds to call to name them" do
      configured = Class.new { def self.call(*) = raise("Called") }
      stub_const("Setting", configured)
      stub_const("Posts::SETTING", configured.new)
      treaty = define_treaty_with_executor("Posts::SETTING")
      treaty.define_singleton_method(:call) { |*| raise("Called") }

      expect { treaty.call!(version: "1", params: {}) }.to raise_definition(
        "TestTreaty, version 1: Executor `Posts::SETTING` must be a Proc, Class or Module, got: Setting"
      )
    end

    describe "without the method that delegate_to names" do
      let(:calls) { [] }
      let(:service) do
        log = calls
        stub_const(
          "Posts::ReportService",
          Class.new do
            define_singleton_method(:call) { |**arguments| log << arguments }
            define_singleton_method(:perform) { |**arguments| log << arguments }
            private_class_method :perform
          end
        )
      end

      { "is misspelled" => :typo, "is private" => :perform }.each do |title, method_name|
        it "is Definition if it #{title}, and nothing is called", :aggregate_failures do
          text = "TestTreaty, version 1: Method '#{method_name}' not found in class 'Posts::ReportService'"

          expect { call(service, method_name) }.to raise_definition(text).without_cause
          expect { call({ service => method_name }) }.to raise_definition(text).without_cause
          expect { call({ "posts/report_service" => method_name }) }.to raise_definition(text).without_cause
          expect(calls).to be_empty
        end
      end
    end

    describe "inside of its file" do
      let(:file) { %r{/reports/v1/create_service\.rb\z} }

      # There is no file for `Reports`, `Reports::V1` and `Reports::V2`, as in most applications.
      def with_service(code, &)
        with_autoloaded(
          {
            "reports/v1/create_service.rb" => code,
            "reports/v2/index_service.rb" => "class Reports::V2::IndexService\nend\n"
          },
          &
        )
      end

      ["reports/v1/create_service", "Reports::V1::CreateService"].each do |name|
        it "does not stop #{name} from being found if there is none" do
          with_service("class Reports::V1::CreateService\n  def self.call(**) = {}\nend\n") do
            expect(call(name).data).to eq(unused: nil)
          end
        end

        {
          "a constant" => ["LIMIT = DEFAULT_LIMIT", NameError],
          "a method" => ["inputt :params", NoMethodError]
        }.each do |title, (body, error)|
          it "is Execution if #{title} in #{name} is misspelled, on every request", :aggregate_failures do
            with_service("class Reports::V1::CreateService\n  #{body}\nend\n") do
              2.times { expect { call(name) }.to raise_service_error(error, raised_in: file) }
            end
          end
        end

        it "is Execution if the file of #{name} defines a class with another name" do
          with_service("class Reports::V1::CreateServise\nend\n") do
            expect { call(name) }.to raise_service_error(
              Zeitwerk::NameError,
              %r{\Aexpected file .+/create_service\.rb to define constant Reports::V1::CreateService, but didn't\z},
              raised_in: %r{/lib/zeitwerk/}
            )
          end
        end

        it "is Execution if the parent of #{name} does not exist and has the same last name" do
          with_service("class Reports::V1::CreateService < Reports::V2::CreateService\nend\n") do
            expect { call(name) }
              .to raise_service_error(NameError, "uninitialized constant Reports::V2::CreateService", raised_in: file)
          end
        end

        it "is Execution if the file of #{name} raises NameError itself" do
          with_service('raise NameError, "No adapter"') do
            expect { call(name) }.to raise_service_error(NameError, "No adapter", raised_in: file)
          end
        end
      end
    end
  end
end
