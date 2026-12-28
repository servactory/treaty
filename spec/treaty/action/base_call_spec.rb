# frozen_string_literal: true

RSpec.describe Treaty::Action::Base, ".call!" do
  def after_failure
    raise ActiveRecord::RecordNotFound, "No draft"
  rescue ActiveRecord::RecordNotFound
    yield
  end

  def raise_execution(message)
    raise_with_status(Treaty::Exceptions::Execution, 500, message)
  end

  describe "does not take the rescued exception for the cause" do
    it "of a wrong type in the response" do
      contract = build_contract(response: proc { integer :age })

      expect { after_failure { contract.respond({ age: "ten" }) } }.to raise_execution(
        "TestTreaty, version 1, response: Attribute 'age' must be an Integer, got String"
      ).without_cause
    end

    {
      nil => [Treaty::Exceptions::SpecifiedVersionNotFound, 400, "Specified version is required for validation"],
      "9" => [Treaty::Exceptions::VersionNotFound, 404, "Version 9 not found in treaty definition"],
      "1" => [Treaty::Exceptions::Deprecated, 410, "Version 1 is deprecated and cannot be used"]
    }.each do |version, (exception, status, text)|
      it "of #{exception.name.demodulize}" do
        treaty = define_treaty do
          version 1 do
            deprecated true
            response 204
            delegate_to ->(**) {}
          end
        end

        expect { after_failure { treaty.call!(version:, params: {}) } }
          .to raise_with_status(exception, status, text).without_cause
      end
    end

    it "of a rejected request" do
      contract = build_contract(request: proc { integer :age })

      expect { after_failure { contract.request({ age: "ten" }) } }.to raise_with_status(
        Treaty::Exceptions::Validation, 422, "Attribute 'age' must be an Integer, got String"
      ).without_cause
    end
  end

  # Ruby itself puts the exception rescued by the application into `cause` of what `Integer("ten")` raises.
  it "names the attribute of a response that cannot be converted" do
    contract = build_contract(response: proc { string :age, cast: :integer })

    expect { after_failure { contract.respond({ age: "ten" }) } }.to raise_execution(
      "TestTreaty, version 1, response: Cast failed for attribute 'age' from 'string' to 'integer'. " \
      "ArgumentError (invalid value for Integer(): \"ten\") <- ActiveRecord::RecordNotFound (No draft)"
    ).without_cause
  end
end
