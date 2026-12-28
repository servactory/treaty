# frozen_string_literal: true

RSpec.describe Treaty::Action::Versions::Execution::Request do
  describe "an error of a service" do
    def raise_execution(message)
      raise_with_status(Treaty::Exceptions::Execution, 500, message)
    end

    def call(*executor, **)
      define_treaty_with_executor(*executor).call!(version: "1", params: {}, **)
    end

    it "is Execution with the original error in cause" do
      service = Class.new(ApplicationService::Base) { input :limit, type: Integer }

      expect { call(service) }
        .to raise_execution(
          "TestTreaty, version 1: Service raised " \
          "ApplicationService::Exceptions::Input ([] Required input `limit` is missing)"
        ).caused_by(ApplicationService::Exceptions::Input, "[] Required input `limit` is missing")
        .raised_in(%r{/lib/servactory/})
    end

    it "names the source of provide if the service reads it and it fails" do
      inventory = build_inventory { provide :posts, from: -> { raise "No connection" } }

      expect { call(->(inventory:) { inventory.posts }, inventory:) }
        .to raise_execution("Inventory item 'posts' raised RuntimeError (No connection)")
        .caused_by(RuntimeError, "No connection").raised_in(__FILE__)
    end

    it "is Execution if the controller has no method for provide" do
      inventory = build_inventory { provide :posts }

      expect { call(->(inventory:) { inventory.posts }, context: Object.new, inventory:) }
        .to raise_error(Treaty::Exceptions::Execution, /\AInventory item 'posts' raised NoMethodError/)
    end

    describe "that does not exist" do
      {
        "Posts::MissingService" => "Posts::MissingService",
        "posts/v9/missing_service" => "Posts::V9::MissingService",
        "missing_service" => "missing_service"
      }.each do |name, class_name|
        it "is Definition for #{name.inspect}" do
          expect { call(name) }
            .to raise_definition("TestTreaty, version 1: Executor class `#{class_name}` not found").without_cause
        end
      end
    end

    it "is Definition if the name belongs to something else" do
      stub_const("Posts::LIMIT", 10)

      expect { call("Posts::LIMIT") }.to raise_definition(
        "TestTreaty, version 1: Executor `Posts::LIMIT` must be a Proc, Class or Module, got: Integer"
      ).without_cause
    end

    { "is misspelled" => :typo, "is private" => :perform }.each do |title, method_name|
      it "is Definition if the method that delegate_to names #{title}" do
        service = stub_const("Posts::ReportService", Class.new { private_class_method def self.perform = {} })

        expect { call(service, method_name) }
          .to raise_definition(
            "TestTreaty, version 1: Method '#{method_name}' not found in class 'Posts::ReportService'"
          ).without_cause
      end
    end

    describe "inside of its file" do
      # There is no file for `Reports` and `Reports::V1`, as in most applications.
      def with_service(code, &)
        with_autoloaded({ "reports/v1/create_service.rb" => code }, &)
      end

      it "is not there if the file is right" do
        with_service("class Reports::V1::CreateService\n  def self.call(**) = {}\nend\n") do
          expect(call("reports/v1/create_service").data).to eq(unused: nil)
        end
      end

      it "is Execution if a constant is misspelled, on every request", :aggregate_failures do
        with_service("class Reports::V1::CreateService\n  LIMIT = DEFAULT_LIMIT\nend\n") do
          2.times do
            expect { call("Reports::V1::CreateService") }.to raise_execution(
              "TestTreaty, version 1: Service raised " \
              "NameError (uninitialized constant Reports::V1::CreateService::DEFAULT_LIMIT)"
            ).raised_in(%r{/reports/v1/create_service\.rb\z})
          end
        end
      end

      it "is Execution if the file defines a class with another name" do
        with_service("class Reports::V1::CreateServise\nend\n") do
          expect { call("reports/v1/create_service") }
            .to raise_error(Treaty::Exceptions::Execution, /to define constant Reports::V1::CreateService, but didn't/)
        end
      end
    end
  end
end
