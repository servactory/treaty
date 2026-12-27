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

  describe "in a process without Servactory" do
    let(:script) do
      <<~RUBY
        require "action_controller/railtie"
        require "treaty"

        class Probe < Rails::Application
          config.eager_load = false
          config.logger = Logger.new(nil)
        end

        Probe.initialize!

        class Report
          def self.call(params:) = { title: params.fetch(:title) || raise("No title") }
        end

        class ReportTreaty < Treaty::Action::Base
          [Report, Report.method(:call).to_proc].each.with_index(1) do |service, number|
            version number do
              request { string :title, :optional }
              response(200) { string :title }
              delegate_to service
            end
          end
        end

        %w[1 2].each do |version|
          puts ReportTreaty.call!(version:, params: { title: "Hello" }).data[:title]
          ReportTreaty.call!(version:, params: { title: nil })
        rescue Treaty::Exceptions::Execution => e
          puts e.message, e.cause.message
        end
        puts defined?(Servactory).inspect
      RUBY
    end

    it "is called, and its error is Execution" do
      place = /, -e:\d+:in [^\n]+/

      expect(run_ruby(script).lines(chomp: true)).to match(
        [
          "Hello", /\AReportTreaty, version 1: Service raised RuntimeError \(No title\)#{place}\z/, "No title",
          "Hello", /\AReportTreaty, version 2: Service raised RuntimeError \(No title\)#{place}\z/, "No title",
          "nil"
        ]
      )
    end
  end
end
