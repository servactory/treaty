# frozen_string_literal: true

RSpec.describe Showcase::FormatTreaty do
  subject(:perform) { described_class.call!(inventory:, version:, params:) }

  let(:inventory) { Treaty::Action::Inventory::Collection.new }

  it_behaves_like "check treaty class info",
                  versions: [
                    {
                      version: "1",
                      segments: [1],
                      default: false,
                      summary: "Showing format option with basic formats in request",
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
                                  format: { is: :uuid, message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :email, message: nil }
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
                                type: :string,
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
                      summary: "Showing format option with date/time formats in request",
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
                                  format: { is: :date, message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :datetime, message: nil }
                                },
                                attributes: {}
                              },
                              example3: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :time, message: nil }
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
                                type: :string,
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
                                type: :string,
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
                      version: "3",
                      segments: [3],
                      default: false,
                      summary: "Showing format option with other formats in request",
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
                                  format: { is: :password, message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :duration, message: nil }
                                },
                                attributes: {}
                              },
                              example3: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :boolean, message: nil }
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
                                type: :string,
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
                                type: :string,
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
                      summary: "Showing format option with advanced mode in request",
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
                                  format: { is: :uuid, message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :email, message: nil }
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
                                type: :string,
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
                      summary: "Showing custom message with format option",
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
                                  format: { is: :email, message: "Invalid email format" }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :uuid, message: Proc }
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
                                type: :string,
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
                              }
                            }
                          }
                        }
                      }
                    }
                  ]

  context "when required data for work is valid" do
    context "with version 1, which checks a UUID and an email" do
      let(:version) { "1" }

      let(:params) do
        {
          showcase: {
            example1: "550e8400-e29b-41d4-a716-446655440000",
            example2: "test@example.com"
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            example1: "550e8400-e29b-41d4-a716-446655440000",
            example2: "test@example.com"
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

      it "returns the strings as they were sent" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 2, which checks a date and times" do
      let(:version) { "2" }

      let(:params) do
        {
          showcase: {
            example1: "2024-01-15",
            example2: "2024-01-15T10:30:00Z",
            example3: "10:30:00"
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            example1: "2024-01-15",
            example2: "2024-01-15T10:30:00Z",
            example3: "10:30:00"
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

      it "returns the strings as they were sent" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 3, which checks a password, a duration and a boolean" do
      let(:version) { "3" }

      let(:params) do
        {
          showcase: {
            example1: "Password1A",
            example2: "P1D",
            example3: "true"
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            example1: "Password1A",
            example2: "P1D",
            example3: "true"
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

      it "returns the strings as they were sent" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 4, which writes format in the full form" do
      let(:version) { "4" }

      let(:params) do
        {
          showcase: {
            example1: "550e8400-e29b-41d4-a716-446655440000",
            example2: "test@example.com"
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            example1: "550e8400-e29b-41d4-a716-446655440000",
            example2: "test@example.com"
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

      it "returns the strings as they were sent" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 5, which gives format a message of its own" do
      let(:version) { "5" }

      context "when data is valid" do
        let(:params) do
          {
            showcase: {
              example1: "test@example.com",
              example2: "550e8400-e29b-41d4-a716-446655440000"
            }
          }
        end

        let(:expected_data) do
          {
            showcase: {
              example1: "test@example.com",
              example2: "550e8400-e29b-41d4-a716-446655440000"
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

        it "returns the strings as they were sent" do
          expect(perform.data).to match(expected_data)
        end
      end

      context "when data is invalid with string message" do
        let(:params) do
          {
            showcase: {
              example1: "invalid-email",
              example2: "550e8400-e29b-41d4-a716-446655440000"
            }
          }
        end

        it "raises error with custom string message", :aggregate_failures do
          expect { perform }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to include("Invalid email format")
            end
          )
        end
      end

      context "when data is invalid with lambda message" do
        let(:params) do
          {
            showcase: {
              example1: "test@example.com",
              example2: "invalid-uuid"
            }
          }
        end

        it "raises error with custom lambda message", :aggregate_failures do
          expect { perform }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to include("example2 is not a valid UUID")
            end
          )
        end
      end
    end
  end
end
