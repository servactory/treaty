# frozen_string_literal: true

RSpec.describe Treaty::Text do
  {
    "UTF-8" => %w[Ошибка Ошибка],
    "UTF-8 with a broken byte" => ["a\xFFb", "a\uFFFDb"],
    "bytes of UTF-8" => ["Ошибка".b, "Ошибка"],
    "bytes that are not a text" => ["a\xFFb".b, "a\uFFFDb"],
    "bytes in US-ASCII" => ["Ошибка".dup.force_encoding(Encoding::US_ASCII), "Ошибка"],
    "Windows-1251" => ["Ошибка".encode(Encoding::Windows_1251), "Ошибка"],
    "Windows-1251 with a byte that it does not define" =>
      ["a\x98b".dup.force_encoding(Encoding::Windows_1251), "a\uFFFDb"],
    "ISO-8859-1" => ["é".encode(Encoding::ISO_8859_1), "é"],
    "UTF-16" => ["Ошибка".encode(Encoding::UTF_16LE), "Ошибка"],
    "UTF-16 with half of a character" => ["\x00\xD8a\x00".dup.force_encoding(Encoding::UTF_16LE), "\uFFFDa"],
    "an encoding that Ruby cannot convert" => ["text".dup.force_encoding(Encoding::UTF_7), "text"],
    "an encoding that Ruby cannot convert, with a broken byte" =>
      ["a\xFFb".dup.force_encoding(Encoding::UTF_7), "a\uFFFDb"],
    "nil" => [nil, ""],
    "an object" => [:title, "title"],
    "an object whose to_s returns nil" => [Class.new { def to_s = nil }.new, ""],
    "an object whose to_s returns a number" => [Class.new { def to_s = 7 }.new, "7"]
  }.each do |title, (value, text)|
    it "makes a text in UTF-8 of #{title}", :aggregate_failures do
      result = described_class.utf8(value)

      expect(result).to eq(text)
      expect(result.encoding).to eq(Encoding::UTF_8)
    end
  end

  it "does not change the string itself" do
    bytes = "Ошибка".b

    expect { described_class.utf8(bytes) }.not_to change(bytes, :encoding)
  end

  describe "texts of exceptions in different encodings" do
    let(:log) { StringIO.new }

    before do
      logger = Logger.new(log, formatter: ->(_severity, _time, _program, text) { text })
      allow(Rails).to receive(:logger).and_return(logger)
    end

    # The body of an answer of `Net::HTTP` is binary, whatever its headers say.
    def refuse_after_binary(exception)
      raise "HTTP 500: Ошибка".b
    rescue RuntimeError
      raise exception, "Заказ не найден"
    end

    def fail_with_binary_after_refusal
      raise ActiveRecord::RecordNotFound, "Заказ не найден"
    rescue ActiveRecord::RecordNotFound
      raise "HTTP 500: Ошибка".b
    end

    {
      ActiveRecord::RecordNotFound => [404, "Request rejected: Not Found"],
      # The name of the status depends on the version of Rack.
      ActiveRecord::RecordNotSaved => [422, /\ARequest rejected: Unprocessable (Content|Entity)\z/]
    }.each do |exception, (status, text)|
      describe "of #{exception}" do
        let(:chain) { "#{exception} (Заказ не найден) <- RuntimeError (HTTP 500: Ошибка)" }

        it "do not change the status #{status} in a service, and the log has them all", :aggregate_failures do
          service = ->(**) { refuse_after_binary(exception) }

          expect { define_treaty_with_executor(service).call!(version: "1", params: {}) }
            .to raise_with_status(Treaty::Exceptions::Rejection, status, text).caused_by(exception, "Заказ не найден")
          expect(log.string).to be_message_with_place("TestTreaty, version 1: Service raised #{chain}", __FILE__)
        end

        it "do not change the status #{status} in `computed:`, and the log has them all", :aggregate_failures do
          example = self
          contract = build_contract(
            request: proc { string :title, computed: -> { example.refuse_after_binary(exception) } }
          )

          expect { contract.request({}) }
            .to raise_with_status(Treaty::Exceptions::Rejection, status, text).caused_by(exception, "Заказ не найден")
          expect(log.string).to be_message_with_place("Computed failed for attribute 'title'. #{chain}", __FILE__)
        end
      end
    end

    it "do not change the refusal of `transform:`, and the log has them all", :aggregate_failures do
      example = self
      contract = build_contract(
        request: proc do
          string :title, transform: { is: ->(**) { example.fail_with_binary_after_refusal }, message: "Неверный заказ" }
        end
      )

      expect { contract.request({ title: "Hello" }) }
        .to raise_with_status(Treaty::Exceptions::Validation, 422, "Неверный заказ")
      expect(log.string).to be_message_with_place(
        "Transform failed for attribute 'title'. " \
        "RuntimeError (HTTP 500: Ошибка) <- ActiveRecord::RecordNotFound (Заказ не найден)",
        __FILE__
      )
    end

    it "are all in Execution of a service" do
      service = ->(**) { fail_with_binary_after_refusal }

      expect { define_treaty_with_executor(service).call!(version: "1", params: {}) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        "TestTreaty, version 1: Service raised " \
        "RuntimeError (HTTP 500: Ошибка) <- ActiveRecord::RecordNotFound (Заказ не найден)"
      ).without_cause.raised_in(__FILE__)
    end

    it "can stand next to a class whose name is in another encoding", :aggregate_failures do
      broken = Class.new(StandardError) { def self.to_s = "Сбой".encode(Encoding::Windows_1251) }
      service = ->(**) { raise broken, "Заказ не найден" }

      expect { define_treaty_with_executor(service).call!(version: "1", params: {}) }.to raise_error(
        Treaty::Exceptions::Execution
      ) { |error|
        expect(error.cause).to be_an_instance_of(broken)
        expect(error.message)
          .to be_message_with_place("TestTreaty, version 1: Service raised Сбой (Заказ не найден)", __FILE__)
      }
    end

    it "are all in Execution of a response whose date fails" do
      example = self
      day = Class.new(Date) do
        define_method(:iso8601) { example.refuse_after_binary(ActiveRecord::RecordNotFound) }
      end.new(2025, 1, 15)
      contract = build_contract(response: proc { date :day, cast: :string })

      expect { contract.respond({ day: }) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        "TestTreaty, version 1: Checking the data raised " \
        "ActiveRecord::RecordNotFound (Заказ не найден) <- RuntimeError (HTTP 500: Ошибка)"
      ).without_cause.raised_in(__FILE__)
    end

    it "do not hide a wrong value of a response, which stands next to the allowed ones" do
      contract = build_contract(response: proc { string :state, in: %w[открыт закрыт] })

      expect { contract.respond({ state: "Ошибка".b }) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        "TestTreaty, version 1, response: Attribute 'state' must be one of: открыт, закрыт. Got: 'Ошибка'"
      )
    end

    it "come to a lambda of `message:` as they are, and it can return them", :aggregate_failures do
      errors = []
      message = ->(error:) { error.tap { errors << error } }
      contract = build_contract(
        response: proc do
          string :title, transform: { is: ->(**) { raise ActiveRecord::RecordNotFound, "Ошибка".b }, message: }
        end
      )

      expect { contract.respond({ title: "Hello" }) }.to raise_with_status(
        Treaty::Exceptions::Execution,
        500,
        "TestTreaty, version 1, response: Ошибка. ActiveRecord::RecordNotFound (Ошибка)"
      ).without_cause.raised_in(__FILE__)
      expect(errors).to eq(["Ошибка".b])
    end
  end
end
