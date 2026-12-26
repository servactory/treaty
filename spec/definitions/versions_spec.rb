# frozen_string_literal: true

RSpec.describe "Declaration of versions" do # rubocop:disable RSpec/DescribeClass
  let(:body) do
    proc do
      request { string :unused, :optional }
      response(200) { string :unused, :optional }
      delegate_to ->(**) { {} }
    end
  end

  it "rejects two default versions" do
    version_body = body

    expect do
      define_treaty do
        version(1, default: true, &version_body)
        version(2, default: true, &version_body)
      end
    end.to raise_declaration_error(
      "Cannot have multiple versions marked as default. Only one version can be the default. " \
      "Please review your treaty definition and ensure only one version has 'default: true'."
    )
  end

  it "rejects a default version that is deprecated" do
    version_body = body

    expect do
      define_treaty do
        version 2, default: true do
          deprecated true
          instance_eval(&version_body)
        end
      end
    end.to raise_declaration_error(
      "Version 2 cannot be both default and deprecated. A default version must be active and usable. " \
      "Either remove 'default: true' or remove the 'deprecated' declaration."
    )
  end

  it "rejects an unknown method" do
    version_body = body

    expect do
      define_treaty do
        version 1 do
          instance_eval(&version_body)
          reqest { string :title }
        end
      end
    end.to raise_declaration_error(
      "Unknown method 'reqest' in version definition. " \
      "Available methods: summary, deprecated, request, response, delegate_to"
    )
  end
end
