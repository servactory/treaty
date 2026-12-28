# frozen_string_literal: true

RSpec.describe Treaty::Entity::Attribute::Option::Base do
  describe "a lambda" do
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

    describe "replaced with an object that has its own `method`" do
      it "works in transform" do
        transform = Class.new do
          def method = :upcase
          def call(value:) = value.public_send(method)
        end.new
        contract = build_contract(request: proc { string :title, transform: })

        expect(contract.request({ title: "Hello" })).to eq(title: "HELLO")
      end

      it "gives the text of a message" do
        message = Class.new do
          def method = "Enter"
          def call(attribute:) = "#{method} the #{attribute}"
        end.new
        contract = build_contract(request: proc { string :title, required: { is: true, message: } })

        expect(contract).to reject_request({ title: "" }).with_message("Enter the title")
      end
    end

    describe "in an element of an array" do
      def hashes_as_large_as(hash)
        ObjectSpace.each_object(Hash).count { |other| other.size >= hash.size }
      end

      # The time of a copy depends on the machine, the number of copies does not.
      def copies_of(hash)
        GC.start
        GC.disable
        existing = hashes_as_large_as(hash)
        yield
        hashes_as_large_as(hash) - existing
      ensure
        GC.enable
      end

      {
        "the copy that Ruby makes for computed" => [:computed, [], 0],
        "the copy that Ruby makes for computed inside of objects" => [:computed, %i[post author], 0],
        "one more copy with the element for if" => [:if, [], 1],
        "one more copy with the element for if inside of objects" => [:if, %i[post author], 1]
      }.each do |title, (option, objects, added)|
        it "costs only #{title}" do
          callable = ->(**attributes) { attributes.key?(:missing) }
          rows = proc { array(:rows) { string :title, :optional, option => callable } }
          contract = build_contract(request: objects.inject(rows) { |inner, name| proc { object(name, &inner) } })
          root = Array.new(3000) { |index| [:"field_#{index}", index] }.to_h
          send_rows = lambda do |count|
            elements = { rows: Array.new(count) { {} } }
            contract.request(root.merge(objects.inject(elements) { |inner, name| { name => inner } }))
          end

          one = copies_of(root) { send_rows.call(1) }
          eleven = copies_of(root) { send_rows.call(11) }
          by_hand = copies_of(root) { callable.call(**root) }

          expect(eleven - one).to eq(10 * (by_hand + added))
        end
      end

      %i[request response].each do |side|
        it "gets the root with the element under the name of the array in a #{side}, an undeclared field too" do
          seen = []
          rows = [{ title: "First" }, { title: "Second" }]
          contract = build_contract(
            side => proc do
              string :note, :optional
              array(:rows) do
                string :title
                string :by_rest, :optional, if: ->(**attributes) { seen.push(attributes) }
                string :by_hash, :optional, if: ->(attributes) { seen.push(attributes) }
                string :all, :optional, computed: ->(**attributes) { attributes.inspect }
              end
            end
          )
          all = contract.through(side, { extra: 1, rows: })[:rows].pluck(:all)

          expect([seen, all]).to eq(
            [rows.flat_map { |row| [{ extra: 1, rows: row }] * 2 }, [{ extra: 1, rows: }.inspect] * 2]
          )
        end
      end

      it "cannot change the root for the others" do
        clear = ->(attributes) { attributes.clear && true }
        contract = build_contract(
          request: proc do
            string :note
            string :first, if: clear
            array(:rows) { string :title, if: clear }
            string :last, :optional, computed: clear
            string :all, :optional, computed: ->(**attributes) { attributes.keys.inspect }
          end
        )
        sent = { note: "Note", first: "a", rows: [{ title: "Hello" }, { title: "Bye" }] }

        expect(contract.request(sent)).to eq(**sent, last: true, all: "[:note, :first, :rows]")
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

    describe "without arguments" do
      %i[request response].each do |side|
        it "works in transform, computed, if and unless of a #{side}" do
          contract = build_contract(
            side => proc do
              string :title, transform: -> { "transformed" }
              string :summary, :optional, computed: -> { "computed" }
              string :shown, if: -> { true }
              string :kept, unless: -> { false }
            end
          )

          expect(contract.through(side, { title: "Hello", shown: "a", kept: "b" }))
            .to eq(title: "transformed", summary: "computed", shown: "a", kept: "b")
        end
      end
    end

    describe "that names one field" do
      %i[request response].each do |side|
        it "gets only it in a #{side}, whatever else was sent" do
          contract = build_contract(
            side => proc do
              string :note
              object(:post) { string :title }
              string :summary, :optional, computed: ->(post:) { post[:title] }
              string :shown, if: ->(post:) { post[:title] == "Hello" }
              string :kept, unless: ->(post:) { post[:title] == "Bye" }
            end
          )
          sent = { note: "Note", post: { title: "Hello" }, shown: "a", kept: "b" }

          expect(contract.through(side, { **sent, extra: 1 })).to eq(**sent, summary: "Hello")
        end
      end

      { "params of a controller" => ActionController::Parameters, "a hash with string keys" => Hash }
        .each do |title, source|
          it "gives computed the root under symbols from #{title}, and a nested value as it came" do
            data = { "post" => { "title" => "Hello" }, "extra" => 1 }
            contract = build_contract(
              request: proc do
                object(:post) { string :title }
                string :by_name, :optional, computed: ->(post:) { post["title"] }
                string :by_rest, :optional, computed: ->(**attributes) { [attributes.keys, attributes[:post]["title"]] }
              end
            )

            expect(contract.request(source == Hash ? data : source.new(data)))
              .to eq(post: { title: "Hello" }, by_name: "Hello", by_rest: [%i[post extra], "Hello"])
          end
        end
    end

    describe "that names a field nobody sent" do
      it "gets nil in a condition, its own value for an optional argument, and no key among the rest" do
        seen = []
        contract = build_contract(
          request: proc do
            integer :flag, :optional
            string :title, if: ->(flag:) { seen.push(flag) }
            string :kind, if: ->(flag: 1) { seen.push(flag) }
            string :note, if: ->(**rest) { seen.push(rest) }
          end
        )
        sent = { title: "Hello", kind: "a", note: "b" }

        expect([contract.request(sent), seen]).to eq([sent, [nil, 1, sent]])
      end

      it "gets the same inside of objects and arrays" do
        seen = []
        contract = build_contract(
          request: proc do
            integer :flag, :optional
            object :post do
              string :title, if: ->(flag:) { seen.push(flag) }
              array(:tags) { string :name, if: ->(flag: 1) { seen.push(flag) } }
            end
          end
        )
        sent = { post: { title: "Hello", tags: [{ name: "ruby" }] } }

        expect([contract.request(sent), seen]).to eq([sent, [nil, 1]])
      end

      {
        computed: "Computed failed for attribute 'title'",
        if: "Conditional evaluation failed for attribute 'title'",
        unless: "Conditional evaluation failed for attribute 'title'"
      }.each do |option, text|
        it "is an error of Ruby in #{option} if the field is not declared either" do
          contract = build_contract(request: proc { string :title, :optional, option => ->(flag:) { flag } })

          expect { contract.request({ title: "Hello" }) }
            .to raise_with_status(Treaty::Exceptions::Execution, 500, "#{text}. ArgumentError (missing keyword: :flag)")
            .caused_by(ArgumentError, "missing keyword: :flag").raised_in(__FILE__)
        end
      end
    end

    it "of computed gets an empty hash as its positional argument if nothing was sent" do
      contract = build_contract(request: proc { string :summary, :optional, computed: ->(attributes) { attributes } })

      expect(contract.request({})).to eq(summary: {})
    end
  end
end
