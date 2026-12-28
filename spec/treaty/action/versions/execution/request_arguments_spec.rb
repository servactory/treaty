# frozen_string_literal: true

RSpec.describe Treaty::Action::Versions::Execution::Request do
  describe "the arguments of a service" do
    ExecutorCatalog.names.each do |name|
      it "are params and inventory for #{ExecutorCatalog.fetch(name).title}" do
        service = ExecutorCatalog.build(name) { |params, inventory| { title: params[:title], posts: inventory.posts } }
        treaty = define_treaty_with_executor(
          service,
          request: proc { string :title },
          response: proc do
            string :title
            string :posts
          end
        )
        inventory = build_inventory { provide :posts, from: "Post" }

        expect(treaty.call!(version: "1", params: { title: "Hello" }, inventory:).data)
          .to eq(title: "Hello", posts: "Post")
      end
    end

    {
      "a class" => -> { Class.new { def self.call(params:) = { title: params[:title] } } },
      "a Servactory service" => lambda do
        Class.new(ApplicationService::Base) do
          input :params, type: Hash
          output :data, type: Hash
          define_method(:call) { outputs.data = { title: inputs.params[:title] } }
        end
      end
    }.each do |title, build|
      it "are only params for #{title} that does not accept inventory" do
        treaty = define_treaty_with_executor(
          build.call, request: proc { string :title }, response: proc { string :title }
        )
        inventory = build_inventory { provide :posts, from: "Post" }

        expect(treaty.call!(version: "1", params: { title: "Hello" }, inventory:).data).to eq(title: "Hello")
      end
    end

    it "do not include inventory if the controller provides nothing" do
      treaty = define_treaty_with_executor(->(inventory:, **) { { posts: inventory } })

      expect { treaty.call!(version: "1", params: {}, inventory: build_inventory { nil }) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        "TestTreaty, version 1: Service raised ArgumentError (missing keyword: :inventory)"
      ).raised_in(__FILE__)
    end

    it "are passed once, whatever the service returns", :aggregate_failures do
      calls = []
      treaty = define_treaty_with_executor(->(params:) { nil.tap { calls << params } }, response: proc {})

      treaty.call!(version: "1", params: {})

      expect(calls).to eq([{}])
    end

    it "are not passed if the request is rejected", :aggregate_failures do
      calls = []
      treaty = define_treaty_with_executor(->(params:) { calls << params }, request: proc { string :title })

      expect { treaty.call!(version: "1", params: {}) }.to raise_error(Treaty::Exceptions::Validation)
      expect(calls).to be_empty
    end

    it "are not mixed up between two threads" do
      both_called = Concurrent::CyclicBarrier.new(2)
      service = lambda do |params:|
        both_called.wait(5) || raise("The other request has not reached the service")
        params
      end
      treaty = define_treaty_with_executor(service, request: proc { string :title }, response: proc { string :title })

      first = Thread.new { treaty.call!(version: "1", params: { title: "First" }).data }
      second = Thread.new { treaty.call!(version: "1", params: { title: "Second" }).data }

      expect([first.value, second.value]).to eq([{ title: "First" }, { title: "Second" }])
    end
  end
end
