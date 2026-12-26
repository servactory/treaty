# frozen_string_literal: true

RSpec.describe "Declaration of a response" do # rubocop:disable RSpec/DescribeClass
  let(:post) { { id: "1", title: "Hello" } }

  def define_treaty_with_responses(post, first_status, second_status)
    define_treaty do
      version 1 do
        request { string :unused, :optional }
        response(first_status) { string :id }
        response(second_status) { string :title }
        delegate_to ->(**) { post }
      end
    end
  end

  [[201, 201], [201, :created], [:created, 201]].each do |first_status, second_status|
    it "adds attributes of response #{second_status.inspect} to response #{first_status.inspect}" do
      treaty = define_treaty_with_responses(post, first_status, second_status)

      expect(treaty.call!(version: "1", params: {}).data).to eq(id: "1", title: "Hello")
    end
  end

  it "accepts a symbol as the status" do
    answer = post
    treaty = define_treaty do
      version 1 do
        request { string :unused, :optional }
        response :created do
          string :id
          string :title
        end
        delegate_to ->(**) { answer }
      end
    end

    expect(treaty.call!(version: "1", params: {}).data).to eq(id: "1", title: "Hello")
  end
end
