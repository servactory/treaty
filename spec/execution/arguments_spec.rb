# frozen_string_literal: true

RSpec.describe "Arguments of a service" do # rubocop:disable RSpec/DescribeClass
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
