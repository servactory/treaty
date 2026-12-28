# frozen_string_literal: true

RSpec.describe Treaty::Exceptions::Rejection do
  describe "#status" do
    {
      Treaty::Exceptions::Validation => 422,
      Treaty::Exceptions::Failure => 422,
      Treaty::Exceptions::SpecifiedVersionNotFound => 400,
      Treaty::Exceptions::VersionNotFound => 404,
      Treaty::Exceptions::Deprecated => 410
    }.each do |exception, status|
      it "is #{status} for #{exception}" do
        expect(exception.new.status).to eq(status)
      end
    end

    it "is the status of the cause for a Rejection" do
      expect do
        raise ActiveRecord::RecordNotFound
      rescue ActiveRecord::RecordNotFound
        raise described_class
      end.to raise_error(an_instance_of(described_class) & have_attributes(status: 404))
    end
  end
end
