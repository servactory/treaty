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

  describe "next to a block" do
    let(:data) { { title: "Hello", status: "draft", note: "Note" } }

    {
      "in one call" => lambda do |side, entity|
        side.call(entity) { string :note }
      end,
      "before the block" => lambda do |side, entity|
        side.call(entity)
        side.call { string :note }
      end,
      "after the block" => lambda do |side, entity|
        side.call { string :note }
        side.call(entity)
      end,
      "inside the block" => lambda do |side, entity|
        side.call do
          string :note
          use_entity entity
        end
      end
    }.each do |title, declaration|
      describe title do
        let(:contract) do
          entity = self.entity

          define_treaty do
            version 1 do
              declaration.call(method(:request), entity)
              declaration.call(->(*args, &block) { response(200, *args, &block) }, entity)
              delegate_to ->(params:) { params }
            end
          end
        end

        it "keeps the attributes of both in a request and in a response" do
          expect(contract.call!(version: "1", params: { **data, admin: true }).data).to eq(data)
        end

        it "requires the attributes of the entity" do
          expect { contract.call!(version: "1", params: { note: "Note" }) }
            .to raise_with_status(Treaty::Exceptions::Validation, 422,
                                  "Attribute 'title' is required but was not provided or is empty")
        end

        it "does not change the entity" do
          contract

          expect(entity.info.attributes.keys).to eq(%i[title status])
        end
      end
    end

    it "puts the attributes of the entity first in one call" do
      entity = self.entity
      treaty = define_treaty do
        version 1 do
          request(entity) { string :note }
          response(200, entity) { string :note }
          delegate_to ->(**) { {} }
        end
      end

      expect(treaty.info.versions.first.values_at(:request, :response).map { |side| side.fetch(:attributes).keys })
        .to all(eq(%i[title status note]))
    end

    it "keeps the attributes of two entities" do
      entity = self.entity
      author = define_entity("AuthorEntity") { string :name }
      treaty = define_treaty do
        version 1 do
          request entity
          request author
          response(200, author)
          response(200, entity)
          delegate_to ->(params:) { params }
        end
      end

      expect(treaty.call!(version: "1", params: { title: "Hello", name: "Ann" }).data)
        .to eq(title: "Hello", status: "draft", name: "Ann")
    end
  end
end
