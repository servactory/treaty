# frozen_string_literal: true

RSpec.describe Treaty do
  it "eager loads every file" do
    expect { Zeitwerk::Loader.eager_load_all }.not_to raise_error
  end
end
