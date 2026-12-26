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

  %i[call perform].each do |method_name|
    it "is called with call! if it is a Servactory service, even if delegate_to names #{method_name}" do
      executor = ExecutorCatalog.build(:servactory) { { answer: "call!" } }
      executor.define_singleton_method(method_name) { |**| { answer: method_name.to_s } }

      expect(answer(executor, method_name)).to eq(answer: "call!")
    end
  end
end
