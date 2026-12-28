# frozen_string_literal: true

# Models of ActiveRecord with tables in the memory of the process. The database of the sandbox is not touched.
#
# An example that needs other methods inherits from a model: `Class.new(RecordCatalog::Post) { ... }`.
#
# @example
#   include_context "with records"
#
#   RecordCatalog::Post.create!(title: "Hello", author: RecordCatalog::Author.create!(name: "Ann"))
module RecordCatalog
  # Every connection to `:memory:` is a database of its own, so there is only one.
  class Record < ActiveRecord::Base
    self.abstract_class = true

    establish_connection(adapter: "sqlite3", database: ":memory:", pool: 1)
  end

  # @!attribute name
  #   @return [String]
  class Author < Record
    self.table_name = "authors"

    has_many :posts, class_name: "RecordCatalog::Post"
  end

  # @!attribute title
  #   @return [String]
  class Post < Record
    self.table_name = "posts"

    belongs_to :author, class_name: "RecordCatalog::Author", optional: true
  end

  # The primary key has a name of its own.
  class Country < Record
    self.table_name = "countries"
    self.primary_key = "code"
  end

  connection = Record.connection_pool.checkout
  connection.create_table(:authors) { |table| table.string :name }
  connection.create_table(:countries, id: false) { |table| table.string :code, primary_key: true }
  connection.create_table(:posts) do |table|
    table.string :title
    table.references :author
    table.timestamps
  end
  Record.connection_pool.checkin(connection)

  # @yield
  # @return [Array<String>] the queries that the block sent to a database
  def self.queries(&block)
    queries = []
    subscriber = ->(event) { queries << event.payload[:sql] unless event.payload[:name] == "SCHEMA" }
    ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record", &block)
    queries
  end
end

RSpec.shared_context "with records" do
  after { [RecordCatalog::Post, RecordCatalog::Author, RecordCatalog::Country].each(&:delete_all) }
end
