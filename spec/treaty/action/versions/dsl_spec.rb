# frozen_string_literal: true

RSpec.describe Treaty::Action::Versions::DSL do
  let(:body) do
    proc do
      request { string :unused, :optional }
      response(200) { string :unused, :optional }
      delegate_to ->(**) { {} }
    end
  end

  it "rejects two default versions" do
    version_body = body

    expect do
      define_treaty do
        version(1, default: true, &version_body)
        version(2, default: true, &version_body)
      end
    end.to raise_definition(
      "TestTreaty: Versions 1 and 2 are both the default. Only one version can be the default"
    )
  end

  describe "in a contract that has a class method `call`" do
    def define_versions(defaults)
      version_body = body

      define_treaty do
        define_singleton_method(:call) { |*| raise("Called") }

        defaults.each { |number, default| version(number, default:, &version_body) }
      end
    end

    it "names the contract with two default versions and does not call it" do
      expect { define_versions({ 1 => true, 2 => true }) }.to raise_definition(
        "TestTreaty: Versions 1 and 2 are both the default. Only one version can be the default"
      )
    end

    it "names the contract with an incorrect default and the class of the value, and calls neither" do
      stub_const("Setting", Class.new { def self.call(*) = raise("Called") })

      expect { define_versions({ 1 => Setting.new }) }.to raise_definition(
        "TestTreaty, version 1: Option 'default' must be true or false, or a lambda that returns one of them, " \
        "got: Setting"
      )
    end
  end

  describe "with a number that is taken" do
    { 1 => "1.0.0", "1.0.0" => 1, [2, 0] => 2 }.each do |first, second|
      it "rejects version #{second.inspect} after version #{first.inspect} and names the place", :aggregate_failures do
        version_body = body
        line = nil

        expect do
          define_treaty do
            line = __LINE__ + 1
            version(first, &version_body)
            version(second, &version_body)
          end
        end.to raise_error(Treaty::Exceptions::Definition) { |error|
          expect(error.message).to eq(
            "Version #{second} is already declared as #{Array(first).join('.')} at #{__FILE__}:#{line}"
          )
        }
      end
    end

    it "rejects the same version declared again on one line" do
      version_body = body

      expect { define_treaty { [1, 1].each { |number| version(number, &version_body) } } }
        .to raise_definition("Version 1 is already declared as 1 at #{__FILE__}:#{__LINE__ - 1}")
    end
  end
end
