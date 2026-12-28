# frozen_string_literal: true

RSpec.describe Treaty::Action::Versions::Execution::Request do
  describe "#execute!" do
    let(:version_factory) do
      instance_double(
        Treaty::Action::Versions::Factory,
        treaty: Posts::CreateTreaty,
        version: 3,
        executor: executor_instance
      )
    end
    let(:request) { described_class.new(version_factory:, validated_params:) }
    let(:validated_params) { { title: "Test Post" } }

    context "when executor is defined as a path-style string" do
      let(:executor_instance) do
        instance_double(
          Treaty::Action::Versions::Executor,
          executor: "posts/stable/create_service",
          method: :call!
        )
      end

      before do
        allow(Posts::Stable::CreateService).to(
          receive(:respond_to?)
            .with(:servactory?)
            .and_return(true)
        )
        allow(Posts::Stable::CreateService).to(
          receive_messages(
            servactory?: true,
            call!: { success: true }
          )
        )
      end

      it "resolves the path-style string to a constant" do
        request.execute!

        expect(Posts::Stable::CreateService).to(
          have_received(:call!)
            .with(params: validated_params)
        )
      end

      it "returns what the class with that name returned" do
        expect(request.execute!).to eq({ success: true })
      end
    end

    context "when executor is defined as a string with underscores" do
      let(:executor_instance) do
        instance_double(
          Treaty::Action::Versions::Executor,
          executor: "posts/v1/create_service",
          method: :call!
        )
      end

      before do
        allow(Posts::V1::CreateService).to(
          receive(:respond_to?)
            .with(:servactory?)
            .and_return(true)
        )
        allow(Posts::V1::CreateService).to(
          receive_messages(
            servactory?: true,
            call!: { success: true }
          )
        )
      end

      it "converts snake_case to CamelCase" do
        request.execute!

        expect(Posts::V1::CreateService).to(
          have_received(:call!)
            .with(params: validated_params)
        )
      end
    end

    context "when executor is defined as a traditional constant string" do
      let(:executor_instance) do
        instance_double(
          Treaty::Action::Versions::Executor,
          executor: "Posts::Stable::CreateService",
          method: :call!
        )
      end

      before do
        allow(Posts::Stable::CreateService).to(
          receive(:respond_to?)
            .with(:servactory?)
            .and_return(true)
        )
        allow(Posts::Stable::CreateService).to(
          receive_messages(
            servactory?: true,
            call!: { success: true }
          )
        )
      end

      it "resolves the string to the constant" do
        request.execute!

        expect(Posts::Stable::CreateService).to(
          have_received(:call!)
            .with(params: validated_params)
        )
      end
    end

    context "when executor is defined as a Class" do
      let(:executor_instance) do
        instance_double(
          Treaty::Action::Versions::Executor,
          executor: Posts::Stable::CreateService,
          method: :call!
        )
      end

      before do
        allow(Posts::Stable::CreateService).to(
          receive(:respond_to?)
            .with(:servactory?)
            .and_return(true)
        )
        allow(Posts::Stable::CreateService).to(
          receive_messages(
            servactory?: true,
            call!: { success: true }
          )
        )
      end

      it "uses the class directly" do
        request.execute!

        expect(Posts::Stable::CreateService).to(
          have_received(:call!)
            .with(params: validated_params)
        )
      end
    end

    context "when executor is defined as a Proc" do
      let(:executor_instance) do
        instance_double(
          Treaty::Action::Versions::Executor,
          executor: executor_proc,
          method: :call
        )
      end
      let(:executor_proc) { ->(params:) { { result: params } } }

      before { allow(executor_proc).to receive(:call).and_call_original }

      it "executes the proc with validated params", :aggregate_failures do
        result = request.execute!

        expect(executor_proc).to(
          have_received(:call)
            .with(params: validated_params)
        )

        expect(result).to eq({ result: validated_params })
      end
    end

    context "when executor is a Servactory service" do
      let(:executor_instance) do
        instance_double(
          Treaty::Action::Versions::Executor,
          executor: Posts::Stable::CreateService,
          method: :call!
        )
      end
      let(:service_result) { { data: {} } }

      before do
        allow(Posts::Stable::CreateService).to(
          receive(:respond_to?)
            .with(:servactory?)
            .and_return(true)
        )
        allow(Posts::Stable::CreateService).to(
          receive_messages(
            servactory?: true,
            call!: service_result
          )
        )
      end

      it "calls the service with params hash" do
        request.execute!

        expect(Posts::Stable::CreateService).to(
          have_received(:call!)
            .with(params: validated_params)
        )
      end
    end

    context "when executor path does not exist" do
      let(:executor_instance) do
        instance_double(
          Treaty::Action::Versions::Executor,
          executor: "nonexistent/path/service",
          method: :call
        )
      end

      it "raises Definition that names the class", :aggregate_failures do
        expect { request.execute! }.to(
          raise_error do |exception|
            expect(exception).to be_a(Treaty::Exceptions::Definition)
            expect(exception.message).to(
              eq("Posts::CreateTreaty, version 3: Executor class `Nonexistent::Path::Service` not found")
            )
          end
        )
      end
    end
  end

  describe "#normalize_constant_name" do
    let(:version_factory) do
      instance_double(
        Treaty::Action::Versions::Factory,
        version: 3,
        executor: nil
      )
    end
    let(:request) { described_class.new(version_factory:, validated_params:) }
    let(:validated_params) { {} }

    context "with filesystem path format" do
      it "converts a simple path to constant name" do
        result = request.send(:normalize_constant_name, "posts/create_service")
        expect(result).to eq("Posts::CreateService")
      end

      it "converts a nested path to constant name" do
        result = request.send(:normalize_constant_name, "gate/api/posts/create_service")
        expect(result).to eq("Gate::API::Posts::CreateService")
      end

      it "converts path with version segments" do
        result = request.send(:normalize_constant_name, "posts/v1/create_service")
        expect(result).to eq("Posts::V1::CreateService")
      end

      it "converts a symbol" do
        result = request.send(:normalize_constant_name, :"posts/stable/service")
        expect(result).to eq("Posts::Stable::Service")
      end
    end

    context "with constant format (::)" do
      it "preserves already formatted constant strings" do
        result = request.send(:normalize_constant_name, "Posts::Stable::CreateService")
        expect(result).to eq("Posts::Stable::CreateService")
      end

      it "preserves constant format with symbols" do
        result = request.send(:normalize_constant_name, :"Posts::Stable::CreateService")
        expect(result).to eq("Posts::Stable::CreateService")
      end
    end

    context "with simple class names" do
      it "keeps a single name in CamelCase" do
        result = request.send(:normalize_constant_name, "CreateService")
        expect(result).to eq("CreateService")
      end

      it "keeps snake_case without a path" do
        result = request.send(:normalize_constant_name, "create_service")
        expect(result).to eq("create_service")
      end
    end
  end

  describe "the service of a contract" do
    let(:service) do
      Class.new do
        def self.call(params:) = { answer: "call: #{params[:title]}" }
        def self.perform(params:) = { answer: "perform: #{params[:title]}" }
      end
    end

    def answer(*executor)
      treaty = define_treaty_with_executor(
        *executor,
        request: proc { string :title },
        response: proc { string :answer }
      )

      treaty.call!(version: "1", params: { title: "Hello" }).data
    end

    ExecutorCatalog.names.each do |name|
      it "can be #{ExecutorCatalog.fetch(name).title}" do
        executor = ExecutorCatalog.build(name) { |params| { answer: "service: #{params[:title]}" } }

        expect(answer(executor)).to eq(answer: "service: Hello")
      end
    end

    {
      "Gate::API::BuildReportService" => ["gate/api/build_report_service", :"gate/api/build_report_service",
                                          :"Gate::API::BuildReportService"],
      "BuildReportService" => [:BuildReportService]
    }.each do |constant, references|
      references.each do |reference|
        it "can be named with #{reference.inspect}" do
          stub_const(constant, service)

          expect(answer(reference)).to eq(answer: "call: Hello")
        end
      end
    end

    it "can be a module" do
      executor = Module.new { def self.call(params:) = { answer: "module: #{params[:title]}" } }

      expect(answer(executor)).to eq(answer: "module: Hello")
    end

    it "can be a module named with its path" do
      stub_const("Posts::BuildReport", Module.new { def self.call(params:) = { answer: "module: #{params[:title]}" } })

      expect(answer("posts/build_report")).to eq(answer: "module: Hello")
    end

    it "is called with the method that delegate_to names" do
      expect(answer(service, :perform)).to eq(answer: "perform: Hello")
    end

    it "is called with the method that delegate_to names in a hash" do
      expect(answer(service => :perform)).to eq(answer: "perform: Hello")
    end

    it "can be named with its path in a hash" do
      stub_const("Posts::BuildReport", service)

      expect(answer("posts/build_report" => :perform)).to eq(answer: "perform: Hello")
    end

    it "can be a lambda in a hash" do
      expect(answer(->(params:) { { answer: "lambda: #{params[:title]}" } } => :call)).to eq(answer: "lambda: Hello")
    end

    it "can be a lambda in a constant" do
      stub_const("Posts::BUILD_REPORT", ->(params:) { { answer: "lambda: #{params[:title]}" } })

      expect(answer("Posts::BUILD_REPORT")).to eq(answer: "lambda: Hello")
    end

    %i[call perform].each do |method_name|
      it "is called with call! if it is a Servactory service and delegate_to names #{method_name}",
         :aggregate_failures do
        executor = ExecutorCatalog.build(:servactory) { { answer: "call!" } }
        executor.define_singleton_method(method_name) { |**| { answer: method_name.to_s } }

        expect(answer(executor, method_name)).to eq(answer: "call!")
        expect(answer(executor => method_name)).to eq(answer: "call!")
      end
    end

    describe "in an application without Servactory" do
      before { hide_const("Servactory") }

      it "is called" do
        expect(answer(service)).to eq(answer: "call: Hello")
      end

      it "raises Execution if it fails" do
        expect { answer(->(**) { raise "No connection" }) }.to raise_with_status(
          Treaty::Exceptions::Execution, 500, "TestTreaty, version 1: Service raised RuntimeError (No connection)"
        ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
      end
    end
  end
end
