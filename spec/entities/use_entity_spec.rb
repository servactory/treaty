# frozen_string_literal: true

RSpec.describe "The use_entity method" do # rubocop:disable RSpec/DescribeClass
  let(:author) do
    define_entity("AuthorEntity") do
      string :name
      string :email, format: :email
    end
  end

  describe "in the root of an entity" do
    let(:post) do
      author = self.author

      define_entity("PostEntity") do
        string :title
        use_entity author
        integer :views, :optional
      end
    end

    let(:data) { { title: "Hello", name: "Ann", email: "ann@example.com", views: 1 } }

    it "adds the attributes to those around it", :aggregate_failures do
      expect(post.info.attributes.keys).to eq(%i[title name email views])
      expect(build_contract(request: post).request({ **data, admin: true })).to eq(data)
    end

    it "keeps their options" do
      expect(build_contract(request: post)).to reject_request({ **data, email: "ann" })
        .with_message("Attribute 'email' has invalid email format")
    end

    it "does not change the entity it takes them from" do
      post

      expect(author.info.attributes.keys).to eq(%i[name email])
    end
  end

  describe "together with other attributes in a block" do
    let(:after_attributes) do
      "In the block of an object or an array, use_entity can be combined only with another use_entity. " \
        "Cannot call use_entity after defining other attributes."
    end
    let(:before_attributes) do
      "In the block of an object or an array, use_entity can be combined only with another use_entity. " \
        "Cannot define attributes after calling use_entity."
    end

    %i[object array].each do |type|
      it "is an error after an attribute of an #{type}" do
        author = self.author
        block = proc do
          string :title
          use_entity author
        end

        expect { build_contract(request: proc { attribute(:post, type, &block) }) }
          .to raise_with_status(Treaty::Exceptions::Definition, 500, after_attributes)
      end

      it "is an error before an attribute of an #{type}" do
        author = self.author
        block = proc do
          use_entity author
          string :title
        end

        expect { build_contract(response: proc { attribute(:post, type, &block) }) }
          .to raise_with_status(Treaty::Exceptions::Definition, 500, before_attributes)
      end
    end

    it "is an error in an object of an entity" do
      author = self.author

      expect do
        define_entity do
          object :post do
            attribute :title, :string
            use_entity author
          end
        end
      end.to raise_with_status(Treaty::Exceptions::Definition, 500, after_attributes)
    end
  end
end
