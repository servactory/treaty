# frozen_string_literal: true

RSpec.describe Treaty::Location do
  describe ".outside?" do
    {
      "a file of the application" => ["/app/services/show.rb:7:in 'call'", true],
      "a file of another gem whose name begins the same way" =>
        ["#{Treaty::Engine.root}/lib/treaty-extra/text.rb:7:in 'utf8'", true],
      "code compiled from a string" => ["<compiled>:1:in '<compiled>'", true],
      "a file under a directory that repeats the path of Treaty" =>
        ["/backup#{Treaty::Engine.root}/lib/treaty/text.rb:7:in 'utf8'", true],
      "a file of Treaty" => ["#{Treaty::Engine.root}/lib/treaty/text.rb:7:in 'utf8'", false],
      "a method of Ruby itself" => ["<internal:kernel>:309:in 'Integer'", false]
    }.each do |title, (line, outside)|
      it "is #{outside} for #{title}" do
        expect(described_class.outside?(line)).to be(outside)
      end
    end
  end
end
