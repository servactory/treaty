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
end
