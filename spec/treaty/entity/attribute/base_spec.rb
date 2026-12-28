# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Base do
  def attributes_of(entity)
    entity.collection_of_attributes.map { |attribute| [attribute, *attributes_of(attribute)] }.flatten
  end

  describe "path" do
    let(:entity) do
      define_entity do
        string :title
        object :author do
          string :email
          object(:_self) { string :phone }
        end
        array(:tags) { string :_self }
        array(:rows) do
          object :_self do
            integer :count
            object(:_self) { integer :total }
          end
        end
        array(:posts) { array(:comments) { string :text } }
        object(:_self) { object(:_self) { string :locale } }
      end
    end

    it "names every place above the attribute, but not groups" do
      expect(attributes_of(entity).map(&:path)).to eq(
        [
          "title",
          "author", "author.email", "author._self", "author.phone",
          "tags", "tags[]",
          "rows", "rows[]", "rows[].count", "rows[]._self", "rows[].total",
          "posts", "posts[].comments", "posts[].comments[].text",
          "_self", "_self", "locale"
        ]
      )
    end
  end

  describe "location" do
    it "is the line of the attribute in the application" do
      line = __LINE__ + 2
      entity = define_entity do
        string :title
        object :author do
          attribute :name, :string
        end
      end

      expect(attributes_of(entity).map(&:location))
        .to eq([line, line + 1, line + 2].map { |number| "#{__FILE__}:#{number}" })
    end
  end

  describe "as an object" do
    let(:entity) do
      define_entity do
        object :author, default: { "name" => "Ann", "tags" => ["a"] } do
          string :name, in: { in: %w[Ann Bob], message: "Choose a name" }
        end
      end
    end

    it "cannot be changed", :aggregate_failures do
      attribute = entity.collection_of_attributes.first

      expect(attributes_of(entity)).to all(be_frozen)
      expect(attribute.collection_of_attributes).to be_frozen
      expect(attribute.options).to be_frozen
      expect(attribute.options.fetch(:default)).to be_frozen
      expect(attribute.options.dig(:default, :is, "tags")).to be_frozen.and all(be_frozen)
    end
  end

  describe "with options that belong to the application" do
    let(:statuses) { [+"draft", +"published"] }
    let(:contract) do
      statuses = self.statuses
      build_contract(request: proc { string :status, in: statuses })
    end

    it "does not change with them", :aggregate_failures do
      contract
      statuses << "archived"
      statuses.first << "s"

      expect(contract).to reject_request({ status: "archived" })
        .with_message("Attribute 'status' must be one of: draft, published. Got: 'archived'")
      expect(contract).to reject_request({ status: "drafts" }).naming(:status)
      expect(contract.request({ status: "draft" })).to eq(status: "draft")
    end
  end
end
