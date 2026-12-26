# frozen_string_literal: true

RSpec.describe Showcase::CastTreaty do
  subject(:perform) { described_class.call!(inventory:, version:, params:) }

  include_context "with frozen time"

  let(:inventory) { Treaty::Action::Inventory::Collection.new }

  it_behaves_like "check treaty class info",
                  versions: [
                    {
                      version: "1",
                      segments: [1],
                      default: false,
                      summary: "Showing cast option with string to datetime in request",
                      deprecated: false,
                      executor: {
                        executor: Proc,
                        method: :call
                      },
                      request: {
                        attributes: {
                          showcase: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              example1: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :datetime, message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :date, message: nil }
                                },
                                attributes: {}
                              },
                              example3: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :time, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      },
                      response: {
                        status: 200,
                        attributes: {
                          showcase: {
                            type: :object,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {
                              example1: {
                                type: :datetime,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :date,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              example3: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      }
                    },
                    {
                      version: "2",
                      segments: [2],
                      default: false,
                      summary: "Showing cast option with datetime to string in response",
                      deprecated: false,
                      executor: {
                        executor: Proc,
                        method: :call
                      },
                      request: {
                        attributes: {
                          showcase: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              example1: {
                                type: :datetime,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :date,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              example3: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      },
                      response: {
                        status: 200,
                        attributes: {
                          showcase: {
                            type: :object,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {
                              example1: {
                                type: :datetime,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :string, message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :date,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :string, message: nil }
                                },
                                attributes: {}
                              },
                              example3: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :string, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      }
                    },
                    {
                      version: "3",
                      segments: [3],
                      default: false,
                      summary: "Showing cast option with integer conversions",
                      deprecated: false,
                      executor: {
                        executor: Proc,
                        method: :call
                      },
                      request: {
                        attributes: {
                          showcase: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              example1: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :boolean, message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :string, message: nil }
                                },
                                attributes: {}
                              },
                              example3: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :integer, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      },
                      response: {
                        status: 200,
                        attributes: {
                          showcase: {
                            type: :object,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {
                              example1: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              example3: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      }
                    },
                    {
                      version: "4",
                      segments: [4],
                      default: false,
                      summary: "Showing cast option with advanced mode in request",
                      deprecated: false,
                      executor: {
                        executor: Proc,
                        method: :call
                      },
                      request: {
                        attributes: {
                          showcase: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              example1: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :datetime, message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :integer, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      },
                      response: {
                        status: 200,
                        attributes: {
                          showcase: {
                            type: :object,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {
                              example1: {
                                type: :datetime,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      }
                    },
                    {
                      version: "5",
                      segments: [5],
                      default: false,
                      summary: "Showing custom message with cast option",
                      deprecated: false,
                      executor: {
                        executor: Proc,
                        method: :call
                      },
                      request: {
                        attributes: {
                          showcase: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              example1: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :datetime, message: "Invalid datetime format" }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :integer, message: Proc }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      },
                      response: {
                        status: 200,
                        attributes: {
                          showcase: {
                            type: :object,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {
                              example1: {
                                type: :datetime,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      }
                    }
                  ]

  context "when required data for work is valid" do
    context "with version 1, which casts strings of the request to dates and times" do
      let(:version) { "1" }

      let(:params) do
        {
          showcase: {
            example1: "2024-01-15T10:30:00Z",
            example2: "2024-01-15",
            example3: "08:45:00"
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            example1: an_instance_of(DateTime).and(eq(DateTime.new(2024, 1, 15, 10, 30, 0))),
            example2: an_instance_of(Date).and(eq(Date.new(2024, 1, 15))),
            example3: a_kind_of(Time).and(eq(Time.utc(2025, 1, 15, 8, 45)))
          }
        }
      end

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 200, version: Gem::Version.new("1"))
      end

      it "leaves out an attribute that the contract does not declare" do
        params[:showcase][:unknown] = "Value"

        expect(perform.data).to match(expected_data)
      end

      it "answers with the status 200" do
        expect(perform.status).to eq(200)
      end

      it "runs version 1" do
        expect(perform.version).to eq(Gem::Version.new("1"))
      end

      it "returns a DateTime, a Date and a Time of today" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 2, which casts dates and times of the response to strings" do
      let(:version) { "2" }

      let(:params) do
        {
          showcase: {
            example1: DateTime.new(2024, 1, 15, 10, 30, 0),
            example2: Date.new(2024, 1, 15),
            example3: Time.utc(2024, 1, 15, 10, 30, 0)
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            example1: "2024-01-15T10:30:00+00:00",
            example2: "2024-01-15",
            example3: "2024-01-15T10:30:00Z"
          }
        }
      end

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 200, version: Gem::Version.new("2"))
      end

      it "leaves out an attribute that the contract does not declare" do
        params[:showcase][:unknown] = "Value"

        expect(perform.data).to match(expected_data)
      end

      it "answers with the status 200" do
        expect(perform.status).to eq(200)
      end

      it "runs version 2" do
        expect(perform.version).to eq(Gem::Version.new("2"))
      end

      it "returns strings in ISO 8601" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 3, which casts integers and a string to other types" do
      let(:version) { "3" }

      let(:params) do
        {
          showcase: {
            example1: 1,
            example2: 42,
            example3: "123"
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            example1: true,
            example2: "42",
            example3: 123
          }
        }
      end

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 200, version: Gem::Version.new("3"))
      end

      it "leaves out an attribute that the contract does not declare" do
        params[:showcase][:unknown] = "Value"

        expect(perform.data).to match(expected_data)
      end

      it "answers with the status 200" do
        expect(perform.status).to eq(200)
      end

      it "runs version 3" do
        expect(perform.version).to eq(Gem::Version.new("3"))
      end

      it "returns true for 1, \"42\" for 42 and 123 for \"123\"" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 4, which writes cast in the full form" do
      let(:version) { "4" }

      let(:params) do
        {
          showcase: {
            example1: "2024-01-15T10:30:00Z",
            example2: "42"
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            example1: an_instance_of(DateTime).and(eq(DateTime.new(2024, 1, 15, 10, 30, 0))),
            example2: 42
          }
        }
      end

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 200, version: Gem::Version.new("4"))
      end

      it "leaves out an attribute that the contract does not declare" do
        params[:showcase][:unknown] = "Value"

        expect(perform.data).to match(expected_data)
      end

      it "answers with the status 200" do
        expect(perform.status).to eq(200)
      end

      it "runs version 4" do
        expect(perform.version).to eq(Gem::Version.new("4"))
      end

      it "returns a DateTime and an integer" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 5, which gives cast a message of its own" do
      let(:version) { "5" }

      context "when data is valid" do
        let(:params) do
          {
            showcase: {
              example1: "2024-01-15T10:30:00Z",
              example2: "42"
            }
          }
        end

        let(:expected_data) do
          {
            showcase: {
              example1: an_instance_of(DateTime).and(eq(DateTime.new(2024, 1, 15, 10, 30, 0))),
              example2: 42
            }
          }
        end

        it "accepts the request" do
          expect(perform).to have_attributes(data: match(expected_data), status: 200, version: Gem::Version.new("5"))
        end

        it "leaves out an attribute that the contract does not declare" do
          params[:showcase][:unknown] = "Value"

          expect(perform.data).to match(expected_data)
        end

        it "answers with the status 200" do
          expect(perform.status).to eq(200)
        end

        it "runs version 5" do
          expect(perform.version).to eq(Gem::Version.new("5"))
        end

        it "returns a DateTime and an integer" do
          expect(perform.data).to match(expected_data)
        end
      end
    end
  end
end
