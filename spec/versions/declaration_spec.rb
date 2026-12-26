# frozen_string_literal: true

RSpec.describe "A declared version" do # rubocop:disable RSpec/DescribeClass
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

  { [201, :created] => 201, [:created, 201] => :created }.each do |(first_status, second_status), status|
    it "answers with #{status.inspect} if it is written before #{second_status.inspect}" do
      treaty = define_treaty_with_responses(post, first_status, second_status)

      expect(treaty.call!(version: "1", params: {}).status).to eq(status)
    end
  end

  it "accepts a name of a status that Rack has replaced" do
    allow(Rack::Utils).to receive(:warn)
    treaty = define_treaty_with_responses(post, 422, :unprocessable_entity)

    expect(treaty.call!(version: "1", params: {}).data).to eq(id: "1", title: "Hello")
  end

  it "does not change together with the strings it was declared with" do
    text = +"First"
    path = +"posts/create_service"
    treaty = define_treaty do
      version 1 do
        summary text
        response 204
        delegate_to path
      end
    end
    [text, path].each { |string| string << "!" }

    expect(treaty.info.versions.first).to include(
      summary: "First", executor: { executor: "posts/create_service", method: :call }
    )
  end

  describe "that has just been loaded" do
    let(:treaty) do
      define_treaty do
        version 1 do
          request { object(:post) { string :title, transform: ->(value:) { value.strip } } }
          response(200) { object(:post) { string :title, transform: ->(value:) { value.upcase } } }
          delegate_to ->(params:) { params }
        end
      end
    end
    let(:version) { treaty.send(:collection_of_versions).find(&:itself) }
    let(:sides) { [version.request_factory, version.response_factory] }

    it "cannot be changed", :aggregate_failures do
      expect([version, version.executor, *sides, *sides.map(&:collection_of_attributes)]).to all(be_frozen)
      expect { version.summary("Late") }.to raise_error(FrozenError)
      expect { version.request { string :late } }.to raise_error(FrozenError)
      expect { version.response(200) { string :late } }.to raise_error(FrozenError)
    end

    it "is ready for requests", :aggregate_failures do
      sides.map(&:collection_of_attributes).each do |attributes|
        expect(attributes.validator).to equal(attributes.validator)
        expect(attributes.transformer).to equal(attributes.transformer)
      end
    end

    it "answers its first two requests at once" do
      treaty
      start = Queue.new
      requests = %w[first second].map do |title|
        Thread.new do
          start.pop
          treaty.call!(version: "1", params: { post: { title: " #{title} " } }).data
        end
      end
      2.times { start << true }

      expect(requests.map(&:value)).to eq([{ post: { title: "FIRST" } }, { post: { title: "SECOND" } }])
    end
  end
end
