# frozen_string_literal: true

RSpec.describe "The service of a contract" do # rubocop:disable RSpec/DescribeClass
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
    it "is called with call! if it is a Servactory service and delegate_to names #{method_name}", :aggregate_failures do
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
