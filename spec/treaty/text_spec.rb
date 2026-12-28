# frozen_string_literal: true

RSpec.describe Treaty::Text do
  {
    "UTF-8 with a broken byte" => ["a\xFFb", "a\uFFFDb"],
    "bytes of UTF-8" => ["Ошибка".b, "Ошибка"],
    "bytes in US-ASCII" => ["Ошибка".dup.force_encoding(Encoding::US_ASCII), "Ошибка"],
    "Windows-1251" => ["Ошибка".encode(Encoding::Windows_1251), "Ошибка"],
    "Windows-1251 with a byte that it does not define" =>
      ["a\x98b".dup.force_encoding(Encoding::Windows_1251), "a\uFFFDb"],
    "an object whose to_s returns nil" => [Class.new { def to_s = nil }.new, ""]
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
    # The body of an answer of `Net::HTTP` is binary, whatever its headers say.
    def fail_with_binary_after_refusal
      raise ActiveRecord::RecordNotFound, "Заказ не найден"
    rescue ActiveRecord::RecordNotFound
      raise "HTTP 500: Ошибка".b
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
  end
end
