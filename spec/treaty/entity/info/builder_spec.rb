# frozen_string_literal: true

RSpec.describe Treaty::Entity::Info::Builder do
  it "shows the attributes of the parent together with its own" do
    parent = define_entity("PostEntity") { object(:author) { string :name } }
    child = stub_const("ChildEntity", Class.new(parent) { integer :views, :optional })

    expect(child.info.attributes).to eq(
      author: {
        type: :object,
        options: { required: { is: true, message: nil } },
        attributes: {
          name: { type: :string, options: { required: { is: true, message: nil } }, attributes: {} }
        }
      },
      views: { type: :integer, options: { required: { is: false, message: nil } }, attributes: {} }
    )
  end
end
