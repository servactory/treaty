# frozen_string_literal: true

RSpec.describe Treaty::Action::Versions::Resolver do
  describe "with a version in the request" do
    let(:treaty) do
      define_treaty do
        version 1 do
          request { string :unused, :optional }
          response(200) { string :answer }
          delegate_to ->(**) { { answer: "from version 1" } }
        end

        version 2, default: true do
          request { string :unused, :optional }
          response(200) { string :answer }
          delegate_to ->(**) { { answer: "from version 2" } }
        end
      end
    end

    ["1.0", "1.0.0", " 1 ", 1, 1.0, Gem::Version.new("1.0")].each do |requested|
      it "finds version 1 for #{requested.inspect}", :aggregate_failures do
        result = treaty.call!(version: requested, params: {})

        expect(result.data).to eq(answer: "from version 1")
        expect(result.version).to eq(Gem::Version.new("1"))
      end
    end

    ["1.0.0.rc1", "v1", "latest", "1..0", "1 0", "1\n2", "../1"].each do |requested|
      it "does not find a version for #{requested.inspect}" do
        expect { treaty.call!(version: requested, params: {}) }.to raise_error(Treaty::Exceptions::VersionNotFound)
      end
    end

    { "in UTF-8" => "1\xFF", "in a header" => "1\xFF".b }.each do |place, requested|
      it "does not find a version for bytes that are not a text #{place}" do
        expect { treaty.call!(version: requested, params: {}) }.to raise_with_status(
          Treaty::Exceptions::VersionNotFound, 404, "Version 1\uFFFD not found in treaty definition"
        )
      end
    end

    it "shows what the client asked for" do
      expect { treaty.call!(version: "3.0", params: {}) }.to raise_with_status(
        Treaty::Exceptions::VersionNotFound, 404, "Version 3.0 not found in treaty definition"
      )
    end

    it "reads the requested version with Semantic, which leaves nothing in memory", :aggregate_failures do
      semantic = Treaty::Action::Versions::Semantic
      allow(semantic).to receive(:parse).and_call_original

      expect { treaty.call!(version: "7.1", params: {}) }.to raise_error(Treaty::Exceptions::VersionNotFound)
      expect(semantic).to have_received(:parse).with("7.1").once
    end

    it "does not take a non-breaking space for a request without a version" do
      expect { treaty.call!(version: "\u00A0", params: {}) }.to raise_with_status(
        Treaty::Exceptions::VersionNotFound, 404, "Version \u00A0 not found in treaty definition"
      )
    end
  end

  describe "the default version" do
    def define_treaty_with_defaults(defaults, switched_off: false)
      define_treaty do
        defaults.each do |number, default|
          version number, default: do
            deprecated switched_off
            response(200) { integer :version }
            delegate_to ->(**) { { version: number } }
          end
        end
      end
    end

    [nil, "  "].each do |requested|
      it "answers if the requested version is #{requested.inspect}", :aggregate_failures do
        treaty = define_treaty do
          1.upto(3) do |number|
            version number, default: number == 2 do
              request { string :unused, :optional }
              response(200) { string :answer }
              delegate_to ->(**) { { answer: "from version #{number}" } }
            end
          end
        end
        result = treaty.call!(version: requested, params: {})

        expect(result.data).to eq(answer: "from version 2")
        expect(result.version).to eq(Gem::Version.new("2"))
      end
    end

    it "is required if the request names none" do
      treaty = define_treaty_with_defaults({ 1 => false })

      expect { treaty.call!(version: nil, params: {}) }.to raise_with_status(
        Treaty::Exceptions::SpecifiedVersionNotFound, 400, "Specified version is required for validation"
      )
    end

    describe "given by a lambda" do
      it "is found anew on every request" do
        current = nil
        treaty = define_treaty_with_defaults({ 1 => -> { current == 1 }, 2 => -> { current == 2 } })

        answers = [1, 2, 1].map do |number|
          current = number
          treaty.call!(version: nil, params: {}).data
        end

        expect(answers).to eq([{ version: 1 }, { version: 2 }, { version: 1 }])
      end

      it "calls every lambda once if the request names no version, otherwise none", :aggregate_failures do
        called = []
        first = lambda do
          called << 1
          false
        end
        second = lambda do
          called << 2
          true
        end
        treaty = define_treaty_with_defaults({ 1 => first, 2 => second })

        expect(called).to be_empty
        expect { treaty.call!(version: "1", params: {}) }.not_to(change(called, :size))
        treaty.call!(version: nil, params: {})
        expect(called).to eq([1, 2])
      end

      { "two lambdas" => [-> { true }, -> { true }], "true and a lambda" => [true, -> { true }] }
        .each do |title, (first, second)|
          it "is an error if #{title} name different versions, but only without a version", :aggregate_failures do
            treaty = define_treaty_with_defaults({ 1 => first, 2 => second })

            expect { treaty.call!(version: nil, params: {}) }.to raise_definition(
              "TestTreaty: Versions 1 and 2 are both the default. Only one version can be the default"
            )
            expect(treaty.call!(version: "2", params: {}).data).to eq(version: 2)
          end
        end

      it "names the versions that are the default at this moment and no others" do
        treaty = define_treaty_with_defaults({ 1 => -> { false }, "2.1" => -> { true }, 3 => -> { true } })

        expect { treaty.call!(version: nil, params: {}) }.to raise_definition(
          "TestTreaty: Versions 2.1 and 3 are both the default. Only one version can be the default"
        )
      end

      it "is an error that does not call a contract with a class method `call`" do
        treaty = define_treaty_with_defaults({ 1 => -> { true }, 2 => -> { true } })
        treaty.define_singleton_method(:call) { |*| raise("Called") }

        expect { treaty.call!(version: nil, params: {}) }.to raise_definition(
          "TestTreaty: Versions 1 and 2 are both the default. Only one version can be the default"
        )
      end

      it "is an error if the lambda returns neither true nor false" do
        treaty = define_treaty_with_defaults({ 1 => false, 2 => -> { "yes" } })

        expect { treaty.call!(version: nil, params: {}) }.to raise_definition(
          "TestTreaty, version 2: Option 'default' must be true or false, or a lambda that returns one of them, " \
          "got: String"
        )
      end

      { "both by lambdas" => [-> { true }, -> { true }],
        "deprecated by a lambda" => [true, -> { true }],
        "default by a lambda" => [-> { true }, true] }.each do |title, (default, deprecated)|
        it "is switched off if it is deprecated, #{title}" do
          treaty = define_treaty_with_defaults({ 2 => default }, switched_off: deprecated)

          expect { treaty.call!(version: nil, params: {}) }.to raise_with_status(
            Treaty::Exceptions::Deprecated, 410, "Version 2 is deprecated and cannot be used"
          )
        end
      end

      it "is an error of the application if the lambda fails" do
        treaty = define_treaty_with_defaults({ 1 => false, 2 => -> { raise "No connection" } })

        expect { treaty.call!(version: nil, params: {}) }.to raise_with_status(
          Treaty::Exceptions::Execution, 500, "Option 'default' of version 2 raised RuntimeError (No connection)"
        ).caused_by(RuntimeError, "No connection").raised_in(__FILE__)
      end

      it "rejects the request if the exception has a status in Rails" do
        treaty = define_treaty_with_defaults({ 2 => -> { raise ActiveRecord::RecordNotFound, "No settings" } })

        expect { treaty.call!(version: nil, params: {}) }
          .to raise_with_status(Treaty::Exceptions::Rejection, 404, "Request rejected: Not Found")
          .caused_by(ActiveRecord::RecordNotFound, "No settings")
      end
    end
  end
end
