# frozen_string_literal: true

RSpec.describe "Entity in several contracts" do # rubocop:disable RSpec/DescribeClass
  let(:entity) do
    define_entity("PostEntity") do
      string :title, transform: ->(value:) { value.strip }
      string :status, :optional, default: "draft"
    end
  end

  let(:writer) do
    entity = self.entity
    echo = ->(params:) { { received: params } }

    define_treaty("Posts::WriteTreaty") do
      version 1 do
        request { object(:post) { use_entity entity } }
        response(200) { object :received, type: Hash }
        delegate_to echo
      end

      version 2 do
        request { array(:posts) { use_entity entity } }
        response(200) { object :received, type: Hash }
        delegate_to echo
      end
    end
  end

  let(:reader) { build_contract(request: entity, response: entity, name: "Posts::ReadTreaty") }

  let(:raw) { { title: " Hello ", status: nil } }
  let(:processed) { { title: "Hello", status: "draft" } }

  it "works in every contract and version as if it were the only one", :aggregate_failures do
    2.times do
      expect(writer.call!(version: "1", params: { post: raw }).data).to eq(received: { post: processed })
      expect(writer.call!(version: "2", params: { posts: [raw] }).data).to eq(received: { posts: [processed] })
      expect(reader.call(params: raw, returns: raw).data).to eq(processed)
      expect(reader.calls.last).to eq(processed)
    end
  end

  describe "in a response, where attributes of a block are optional" do
    it "keeps its attributes required" do
      contract = build_contract(response: entity)

      expect(contract).to reject_response({ status: "draft" }).naming(:title)
    end

    it "keeps them required inside a block" do
      entity = self.entity
      contract = build_contract(response: proc { object(:post) { use_entity entity } })

      expect(contract).to reject_response({ post: { status: "draft" } })
    end
  end

  it "stays as it was declared" do
    writer.call!(version: "1", params: { post: raw })
    reader.call(params: raw, returns: raw)

    expect(entity.info.attributes).to match(
      title: {
        type: :string,
        options: { required: { is: true, message: nil }, transform: { is: kind_of(Proc), message: nil } },
        attributes: {}
      },
      status: {
        type: :string,
        options: { required: { is: false, message: nil }, default: { is: "draft", message: nil } },
        attributes: {}
      }
    )
  end
end
