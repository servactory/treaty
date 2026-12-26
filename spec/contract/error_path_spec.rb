# frozen_string_literal: true

RSpec.describe "What an error blames" do # rubocop:disable RSpec/DescribeClass
  describe "the class of the value" do
    let(:contract) { build_contract(request: proc { string :title }) }

    { true => "TrueClass", false => "FalseClass" }.each do |value, class_name|
      it "is #{class_name} for #{value}" do
        expect(contract).to reject_request({ title: value })
          .with_message("Attribute 'title' must be a String, got #{class_name}")
      end
    end
  end

  describe "the first wrong attribute in the order of declaration" do
    let(:contract) do
      build_contract(
        request: proc do
          string :title, :required
          integer :views
          string :status, in: %w[draft published]
          string :email, format: :email
        end
      )
    end

    {
      title: {},
      views: { title: "Hello" },
      status: { title: "Hello", views: 1 },
      email: { title: "Hello", views: 1, status: "draft" }
    }.each do |blamed, valid|
      it "is #{blamed} after #{valid.size} valid ones" do
        wrong = { email: "ann", status: "archived", views: "1", title: "" }

        expect(contract).to reject_request(wrong.merge(valid)).naming(blamed)
      end
    end

    it "is an attribute of a group that is declared before the others" do
      contract = build_contract(
        request: proc do
          object(:_self) { integer :page }
          string :title
        end
      )

      expect(contract).to reject_request({ page: "1", title: 1 }).naming(:page)
    end
  end

  describe "the path of the attribute" do
    let(:contract) do
      build_contract(
        request: proc do
          object(:_self) { integer :page, :optional }
          object(:post, :optional) do
            object(:author, :optional) { string :email }
            object(:_self, :optional) { string :slug }
          end
          array(:tags, :optional) { string :_self }
          array(:posts, :optional) { string :title }
          array(:matrix, :optional) { array(:_self) { integer :_self } }
        end
      )
    end

    {
      { page: "1" } => "Attribute 'page' must be an Integer, got String",
      { post: { author: { email: 1 } } } => "Attribute 'post.author.email' must be a String, got Integer",
      { post: { slug: 1 } } => "Attribute 'post.slug' must be a String, got Integer",
      { tags: ["ruby", 1] } => "Attribute 'tags[1]' must be a String, got Integer",
      { posts: [{ title: "Hello" }, { title: 1 }] } => "Attribute 'posts[1].title' must be a String, got Integer",
      { posts: ["Hello"] } => "Attribute 'posts[0]' must be a Hash (object), got String",
      { matrix: [[1], ["2"]] } => "Attribute 'matrix[1][0]' must be an Integer, got String"
    }.each do |params, message|
      it "is in the message: #{message}" do
        expect(contract).to reject_request(params).with_message(message)
      end
    end
  end
end
