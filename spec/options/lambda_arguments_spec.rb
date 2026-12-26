# frozen_string_literal: true

RSpec.describe "The lambda of an option" do # rubocop:disable RSpec/DescribeClass
  callable = ->(&body) { Object.new.tap { |object| object.define_singleton_method(:call, &body) } }

  {
    "replaced with a proc" => {
      transform: proc { |value:| value.upcase },
      computed: proc { |**attributes| attributes[:note].upcase },
      message: proc { |attribute:, value:| "#{attribute} is #{value.inspect}" }
    },
    "replaced with an object that responds to call" => {
      transform: callable.call { |value:| value.upcase },
      computed: callable.call { |**attributes| attributes[:note].upcase },
      message: callable.call { |attribute:, value:| "#{attribute} is #{value.inspect}" }
    }
  }.each do |form, lambdas|
    describe form do
      it_behaves_like "an option on every level", :string, { transform: lambdas[:transform] },
                      passes: { "Hello" => "HELLO" }, levels: %i[root]
      it_behaves_like "an option on every level", :string, { computed: lambdas[:computed], required: false },
                      passes: { "Hello" => "NOTE" }, levels: %i[root]
      it_behaves_like "an option on every level", :string,
                      { required: { is: true, message: lambdas[:message] } },
                      rejects: [""], message: 'field is ""', levels: %i[root]
    end
  end

  {
    "with one positional argument" => ->(input) { input },
    "replaced with an object whose call takes one positional argument" => callable.call { |input| input }
  }.each do |form, identity|
    describe form do
      it_behaves_like "an option on every level", :string, { transform: identity },
                      passes: { "Hello" => { value: "Hello" } }, levels: %i[root]
      it_behaves_like "an option on every level", :string, { computed: identity, required: false },
                      passes: { "Hello" => { note: "Note", field: "Hello" } }, levels: %i[root]
    end
  end

  {
    "with one positional argument" => ->(body) { ->(input) { body.call(input) } },
    "replaced with an object whose call takes one positional argument" =>
      ->(body) { callable.call { |input| body.call(input) } }
  }.each do |form, build|
    it "gets all details of a message as a hash #{form}", :aggregate_failures do
      received = nil
      message = build.call(lambda do |input|
        received = input
        "Choose a status"
      end)
      contract = build_contract(request: proc { string :status, in: { in: %w[draft], message: } })

      expect(contract).to reject_request({ status: "archived" }).with_message("Choose a status")
      expect(received).to eq(attribute: :status, value: "archived", allowed_values: %w[draft])
    end
  end

  describe "of default" do
    it_behaves_like "an option on every level", :string, { default: proc { "draft" }, required: false },
                    passes: { nil => "draft" }, levels: %i[root]

    it "is not replaced with an object that responds to call: the object is the value" do
      status = Class.new(String) { def call = "called" }.new("draft")
      contract = build_contract(request: proc { string :status, :optional, default: status })

      expect(contract.request({ status: nil })).to eq(status: "draft")
    end
  end

  describe "that names fields of the root" do
    { "params of a controller" => :itself, "a hash with string keys" => :to_unsafe_h }.each do |title, form|
      it "gets them under symbols from #{title}, and a nested value as it came" do
        params = ActionController::Parameters.new({ post: { title: "Hello" }, admin: true }).public_send(form)
        contract = build_contract(
          request: proc do
            object(:post) { string :title, if: ->(post:) { post["title"] == "Hello" } }
            string :names, :optional, computed: ->(**attributes) { attributes.keys.inspect }
          end
        )

        expect(contract.request(params)).to eq(post: { title: "Hello" }, names: "[:post, :admin]")
      end
    end

    it "gets nil for a declared one that was not sent, and its own value for an optional argument" do
      contract = build_contract(
        request: proc do
          string :kind, :optional
          string :seen, :optional, computed: ->(kind:, page: 1) { [kind, page].inspect }
        end
      )

      expect(contract.request({})).to eq(seen: "[nil, 1]")
    end
  end
end
