# frozen_string_literal: true

RSpec.describe "String type" do # rubocop:disable RSpec/DescribeClass
  it_behaves_like "a type", :string

  it "takes a space for a required attribute as a value" do
    contract = build_contract(
      request: proc { string :title, :required },
      response: proc { string :title, :required }
    )

    result = contract.call(params: { title: " " }, returns: { title: " " })

    expect([contract.calls, result.data]).to eq([[{ title: " " }], { title: " " }])
  end

  it "rejects an uploaded file" do
    contract = build_contract(request: proc { string :avatar })
    file = ActionDispatch::Http::UploadedFile.new(tempfile: StringIO.new("content"), filename: "avatar.png")

    expect(contract).to reject_request({ avatar: file }).naming(:avatar)
  end

  describe "with params of a controller in place of a string" do
    it "calls them a Hash" do
      contract = build_contract(request: proc { string :title })

      expect(contract).to reject_request(ActionController::Parameters.new({ title: { text: "Hello" } }))
        .with_message("Attribute 'title' must be a String, got Hash")
    end

    it "gives the message their own class" do
      validator = Treaty::Entity::Attribute::Option::Validators::TypeValidator.new(
        attribute_name: :title,
        attribute_path: "title",
        attribute_type: :string,
        option_schema: { message: ->(actual_type:, **) { "Got #{actual_type}" } }
      )

      expect { validator.validate_value!({ text: "Hello" }.with_indifferent_access, build_scope) }
        .to raise_error(Treaty::Exceptions::Validation, "Got ActiveSupport::HashWithIndifferentAccess")
    end
  end
end
