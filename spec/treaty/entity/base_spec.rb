# frozen_string_literal: true

RSpec.describe Treaty::Entity::Base do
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
    it "keeps them required inside a block" do
      entity = self.entity
      contract = build_contract(response: proc { object(:post) { use_entity entity } })

      expect(contract).to reject_response({ post: { status: "draft" } })
    end
  end

  describe "next to a block" do
    let(:data) { { title: "Hello", status: "draft", note: "Note" } }

    {
      "in one call" => lambda do |side, entity|
        side.call(entity) { string :note }
      end,
      "inside the block" => lambda do |side, entity|
        side.call do
          use_entity entity
          string :note
        end
      end
    }.each do |title, declaration|
      it "keeps the attributes of both in a request and in a response #{title}, first those of the entity",
         :aggregate_failures do
        entity = self.entity
        treaty = define_treaty do
          version 1 do
            declaration.call(method(:request), entity)
            declaration.call(->(*args, &block) { response(200, *args, &block) }, entity)
            delegate_to ->(params:) { params }
          end
        end

        expect(treaty.call!(version: "1", params: { **data, admin: true }).data.to_a).to eq(data.to_a)
        expect(entity.info.attributes.keys).to eq(%i[title status])
      end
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
