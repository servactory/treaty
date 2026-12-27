# frozen_string_literal: true

RSpec.describe "The result of a service" do # rubocop:disable RSpec/DescribeClass
  def raise_execution(text)
    raise_with_status(Treaty::Exceptions::Execution, 500, "TestTreaty, version 1: #{text}")
  end

  %i[class lambda].each do |kind|
    describe "that is #{ExecutorCatalog.fetch(kind).title}" do
      def answer(result, kind, response: proc { string :id })
        service = ExecutorCatalog.build(kind) { result }

        define_treaty_with_executor(service, response:).call!(version: "1", params: {}).data
      end

      it "is the hash itself, even if it has the key data" do
        expect(answer({ data: "of the hash" }, kind, response: proc { string :data })).to eq(data: "of the hash")
      end

      it "is data of the result of a Servactory service" do
        report = Class.new(ApplicationService::Base) do
          output :data, type: Hash
          define_method(:call) { outputs.data = { id: "of the data" } }
        end

        expect(answer(report.call!, kind)).to eq(id: "of the data")
      end

      it "is data of an object that has it" do
        report_class = Class.new do
          def id = "of the report"
          def data = { id: "of the data" }
        end

        expect(answer(report_class.new, kind)).to eq(id: "of the data")
      end

      it "is data of a struct that has it" do
        report = Struct.new(:id, :data).new("of the report", { id: "of the data" })

        expect(answer(report, kind)).to eq(id: "of the data")
      end

      it "is data of the result of another contract" do
        other = build_contract(response: proc { string :id }, name: "OtherTreaty")

        expect(answer(other.call(returns: { id: "of the other" }), kind)).to eq(id: "of the other")
      end

      it "is data inside of a delegator that is not around a model" do
        report = SimpleDelegator.new(Struct.new(:data).new({ id: "of the data" }))

        expect(answer(report, kind)).to eq(id: "of the data")
      end

      it "is the object itself if its data is private" do
        report_class = Class.new do
          def id = "of the report"

          private

          def data = raise("Not expected")
        end

        expect(answer(report_class.new, kind)).to eq(id: "of the report")
      end

      it "names the type of data that is not an answer" do
        expect { answer(Struct.new(:data).new("text"), kind) }
          .to raise_execution("Service must return a Hash or an object with fields, got String")
      end

      it "names the type of data even if the class itself can be called" do
        list_class = Class.new(Array) do
          def self.call(*) = raise("Not expected")
          def self.to_s = "PostList"
        end

        expect { answer(Struct.new(:data).new(list_class.new), kind) }
          .to raise_execution("Service must return a Hash or an object with fields, got PostList")
      end

      it "is Execution without a cause if data fails with an exception that has a status" do
        report_class = Class.new { def data = raise(ActiveRecord::RecordNotFound, "Couldn't find Report") }

        expect { answer(report_class.new, kind) }.to raise_execution(
          "Service raised ActiveRecord::RecordNotFound (Couldn't find Report)"
        ).without_cause.raised_in(__FILE__)
      end

      it "is Execution if the object fails when it is asked about data" do
        report_class = Class.new { def respond_to_missing?(*) = raise("No connection") }

        expect { answer(report_class.new, kind) }
          .to raise_execution("Service raised RuntimeError (No connection)")
          .caused_by(RuntimeError, "No connection").raised_in(__FILE__)
      end

      it "is not read if the response has no attributes" do
        report_class = Class.new { def data = raise("Not expected") }

        expect(answer(report_class.new, kind, response: proc {})).to eq({})
      end

      describe "and returns a model" do
        include_context "with records"

        {
          "a column" => proc { attribute :data, :string, default: "of the model" },
          "an association" => proc { belongs_to :data, class_name: "RecordCatalog::Author", foreign_key: :author_id },
          "a method" => proc { def data = raise("Not expected") }
        }.each do |title, body|
          it "is the model itself if data is #{title}", :aggregate_failures do
            model = stub_const("Report", Class.new(RecordCatalog::Post, &body))
            report = model.new(title: "Hello", author: RecordCatalog::Author.new(name: "Ann"))

            [report, SimpleDelegator.new(report)].each do |result|
              expect(answer(result, kind, response: proc { string :title })).to eq(title: "Hello")
            end
          end
        end

        it "has data among its fields" do
          model = stub_const("Report", Class.new(RecordCatalog::Post) { attribute :data, :string, default: "Text" })

          expect(answer(model.new, kind, response: proc { string :data })).to eq(data: "Text")
        end
      end

      it "is the model itself if it is not a record" do
        model = Class.new do
          include ActiveModel::Model
          include ActiveModel::Attributes

          attribute :id, :string
          attribute :data, :string
        end

        expect(answer(model.new(id: "of the model", data: "Text"), kind)).to eq(id: "of the model")
      end
    end
  end

  describe "that is a Servactory service" do
    def answer(response, &body)
      service = Class.new(ApplicationService::Base, &body)

      define_treaty_with_executor(service, response:).call!(version: "1", params: {}).data
    end

    it "is data of its result" do
      result = answer(proc { string :id }) do
        output :data, type: Hash
        output :id, type: String
        define_method(:call) do
          outputs.data = { id: "of the data" }
          outputs.id = "of the result"
        end
      end

      expect(result).to eq(id: "of the data")
    end

    it "is its result if there is no output with the name data" do
      result = answer(proc { object(:post) { string :title } }) do
        output :post, type: Hash
        define_method(:call) { outputs.post = { title: "Hello", admin: true } }
      end

      expect(result).to eq(post: { title: "Hello" })
    end
  end
end
