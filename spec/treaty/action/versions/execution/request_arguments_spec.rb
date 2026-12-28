# frozen_string_literal: true

RSpec.describe Treaty::Action::Versions::Execution::Request do
  describe "the arguments of a service" do
    ExecutorCatalog.names.each do |name|
      describe "that is #{ExecutorCatalog.fetch(name).title}" do
        let(:calls) { [] }
        let(:service) do
          ExecutorCatalog.build(name) do |params|
            calls << params
            {}
          end
        end

        it "include inventory" do
          posts = nil
          reader = ExecutorCatalog.build(name) do |_params, inventory|
            posts = inventory&.posts
            {}
          end

          define_treaty_with_executor(reader).call!(
            version: "1", params: {}, inventory: build_inventory { provide :posts, from: "Post" }
          )

          expect(posts).to eq("Post")
        end

        it "are passed once" do
          treaty = define_treaty_with_executor(service, request: proc { string :title })

          treaty.call!(version: "1", params: { title: "Hello" })

          expect(calls).to eq([{ title: "Hello" }])
        end

        it "include params of an empty request" do
          define_treaty_with_executor(service, request: proc {}).call!(version: "1", params: {})

          expect(calls).to eq([{}])
        end

        it "do not include an optional field that the client has not sent" do
          treaty = define_treaty_with_executor(service, request: proc { string :title, :optional })

          treaty.call!(version: "1", params: {})

          expect(calls).to eq([{}])
        end

        it "are not passed if the request is rejected", :aggregate_failures do
          treaty = define_treaty_with_executor(service, request: proc { string :title, :required })

          expect { treaty.call!(version: "1", params: {}) }.to raise_error(Treaty::Exceptions::Validation)
          expect(calls).to be_empty
        end

        {
          "is not found" => ["2", Treaty::Exceptions::VersionNotFound],
          "is deprecated" => ["1", Treaty::Exceptions::Deprecated]
        }.each do |reason, (version, error)|
          it "are not passed if the version #{reason}", :aggregate_failures do
            executor = service
            treaty = define_treaty do
              version 1 do
                deprecated true
                request { string :unused, :optional }
                response(200) { string :unused, :optional }
                delegate_to executor
              end
            end

            expect { treaty.call!(version:, params: {}) }.to raise_error(error)
            expect(calls).to be_empty
          end
        end

        it "are not mixed up between two threads" do
          both_called = Concurrent::CyclicBarrier.new(2)
          echo = ExecutorCatalog.build(name) do |params|
            both_called.wait(5) || raise("The other request has not reached the service")
            params
          end
          treaty = define_treaty_with_executor(echo, request: proc { string :title }, response: proc { string :title })

          first = Thread.new { treaty.call!(version: "1", params: { title: "First" }).data }
          second = Thread.new { treaty.call!(version: "1", params: { title: "Second" }).data }

          expect([first.value, second.value]).to eq([{ title: "First" }, { title: "Second" }])
        end
      end
    end

    describe "whose result is not an answer" do
      let(:results) { [nil, false] }
      let(:calls) { [] }

      {
        "a class" => ->(service) { [Class.new.tap { |owner| owner.define_singleton_method(:call, &service) }] },
        "a class with a method of its own" => lambda do |service|
          [Class.new.tap { |owner| owner.define_singleton_method(:perform, &service) }, :perform]
        end,
        "a module" => ->(service) { [Module.new.tap { |owner| owner.define_singleton_method(:call, &service) }] },
        "a lambda" => ->(service) { [service] },
        "a Servactory service" => lambda do |service|
          [
            Class.new(ApplicationService::Base) do
              input :params, type: Hash, required: false
              output :data, type: [Hash, NilClass, FalseClass]
              define_method(:call) { outputs.data = service.call(params: inputs.params) }
            end
          ]
        end
      }.each do |title, build|
        it "are passed once to #{title} that returns nil or false", :aggregate_failures do
          log = calls

          results.each do |result|
            executor = build.call(->(params:) { result.tap { log << params } })
            define_treaty_with_executor(*executor, response: proc {}).call!(version: "1", params: {})

            expect(calls).to eq([{}])
            calls.clear
          end
        end
      end

      it "are passed once to a class named with its path", :aggregate_failures do
        log = calls
        service = Class.new { define_singleton_method(:call) { |params:| nil.tap { log << params } } }
        stub_const("Posts::ReportService", service)
        treaty = define_treaty_with_executor("posts/report_service")

        expect { treaty.call!(version: "1", params: {}) }.to raise_with_status(
          Treaty::Exceptions::Execution, 500,
          "TestTreaty, version 1: Service must return a Hash or an object with fields, got NilClass"
        )
        expect(calls).to eq([{}])
      end
    end

    describe "that does not accept inventory" do
      {
        "a class" => -> { Class.new { def self.call(params:) = { title: params[:title] } } },
        "a lambda" => -> { ->(params:) { { title: params[:title] } } },
        "a Servactory service" => lambda do
          Class.new(ApplicationService::Base) do
            input :params, type: Hash
            output :data, type: Hash
            define_method(:call) { outputs.data = { title: inputs.params[:title] } }
          end
        end
      }.each do |title, build|
        it "are only params for #{title}" do
          treaty = define_treaty_with_executor(
            build.call, request: proc { string :title }, response: proc { string :title }
          )
          inventory = build_inventory { provide :posts, from: "Post" }

          expect(treaty.call!(version: "1", params: { title: "Hello" }, inventory:).data).to eq(title: "Hello")
        end
      end
    end

    describe "that is a class with something unusual" do
      {
        "its own `method`" => proc do
          class << self
            attr_accessor :method

            def call(params:) = { title: "#{method} #{params[:title]}" }
          end
          self.method = "POST"
        end,
        "method_missing in place of the method" => proc do
          define_singleton_method(:method_missing) do |name, **arguments|
            name == :call ? { title: "POST #{arguments.dig(:params, :title)}" } : super(name, **arguments)
          end
          define_singleton_method(:respond_to_missing?) { |name, all = false| name == :call || super(name, all) }
        end
      }.each do |title, body|
        it "are passed to a class with #{title}" do
          treaty = define_treaty_with_executor(
            Class.new(&body), request: proc { string :title }, response: proc { string :title }
          )

          expect(treaty.call!(version: "1", params: { title: "Hello" }).data).to eq(title: "POST Hello")
        end
      end
    end

    describe "that accepts nothing" do
      {
        "a class" => -> { Class.new { def self.call = { title: "Hello" } } },
        "a lambda" => -> { -> { { title: "Hello" } } },
        "a Servactory service" => lambda do
          Class.new(ApplicationService::Base) do
            output :data, type: Hash
            define_method(:call) { outputs.data = { title: "Hello" } }
          end
        end
      }.each do |title, build|
        it "are not passed to #{title}" do
          treaty = define_treaty_with_executor(
            build.call, request: proc { string :title }, response: proc { string :title }
          )
          inventory = build_inventory { provide :posts, from: "Post" }

          expect(treaty.call!(version: "1", params: { title: "Sent" }, inventory:).data).to eq(title: "Hello")
        end
      end
    end

    describe "that requires inventory while the controller provides nothing" do
      {
        "a class" => [-> { Class.new { def self.call(params:, inventory:) = { params => inventory } } },
                      "ArgumentError (missing keyword: :inventory)", __FILE__],
        "a lambda" => [-> { ->(inventory:, **) { { posts: inventory } } },
                       "ArgumentError (missing keyword: :inventory)", __FILE__],
        "a Servactory service" => [
          lambda do
            Class.new(ApplicationService::Base) { input :inventory, type: Treaty::Action::Executor::Inventory }
          end,
          "ApplicationService::Exceptions::Input ([] Required input `inventory` is missing)",
          %r{/lib/servactory/}
        ]
      }.each do |title, (build, error, file)|
        it "are an error of #{title}" do
          treaty = define_treaty_with_executor(build.call)

          [nil, build_inventory { nil }].each do |inventory|
            expect { treaty.call!(version: "1", params: {}, inventory:) }.to raise_with_status(
              Treaty::Exceptions::Execution, 500, "TestTreaty, version 1: Service raised #{error}"
            ).raised_in(file)
          end
        end
      end
    end

    forms = Class.new do
      def self.keywords(**arguments) = { received: arguments }
      def self.positional(input) = { received: input }
      def self.splat(*arguments) = { received: arguments.sole }
    end

    {
      "a class method with **" => [forms, :keywords],
      "a class method with one positional argument" => [forms, :positional],
      "a class method with *" => [forms, :splat],
      "a lambda with **" => [->(**arguments) { { received: arguments } }],
      "a lambda with one positional argument" => [->(input) { { received: input } }],
      "a lambda with *" => [->(*arguments) { { received: arguments.sole } }]
    }.each do |form, executor|
      describe "that is #{form}" do
        let(:treaty) do
          define_treaty_with_executor(
            *executor,
            request: proc { string :title },
            response: proc { object :received, type: Hash }
          )
        end

        it "are one hash with params" do
          result = treaty.call!(version: "1", params: { title: "Hello" })

          expect(result.data).to eq(received: { params: { title: "Hello" } })
        end

        it "are one hash with params and inventory" do
          inventory = build_inventory { provide :posts, from: "Post" }
          result = treaty.call!(version: "1", params: { title: "Hello" }, inventory:)

          expect(result.data).to match(
            received: { params: { title: "Hello" }, inventory: have_attributes(posts: "Post") }
          )
        end
      end
    end
  end
end
