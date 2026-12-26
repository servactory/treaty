# frozen_string_literal: true

RSpec.describe Showcase::DefaultTreaty do
  subject(:perform) { described_class.call!(inventory:, version:, params:) }

  let(:inventory) { Treaty::Action::Inventory::Collection.new }

  it_behaves_like "check treaty class info",
                  versions: [
                    {
                      version: "1",
                      segments: [1],
                      default: false,
                      summary: "Showing default value in request",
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
                                  default: { is: "Example 1", message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  default: { is: "Example 2", message: nil }
                                },
                                attributes: {}
                              },
                              example3: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  default: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              example4: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  default: { is: Proc, message: nil }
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
                              },
                              example4: {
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
                      summary: "Showing default value in response",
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
                              },
                              example4: {
                                type: :string,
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
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  default: { is: "Example 1", message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  default: { is: "Example 2", message: nil }
                                },
                                attributes: {}
                              },
                              example3: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  default: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              example4: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  default: { is: Proc, message: nil }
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
                      summary: "Showing custom message with required option",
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
                                  required: { is: true, message: "Example1 is required" }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: true, message: Proc }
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
    context "with version 1, which has defaults in the request" do
      let(:version) { "1" }

      let(:params) do
        {
          showcase: {
            example1: nil,
            example2: nil,
            example3: nil,
            example4: nil
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            example1: "Example 1",
            example2: "Example 2",
            example3: "Example 3",
            example4: "Example 4"
          }
        }
      end

      it "accepts nil in place of every attribute" do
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

      it "puts a default in place of nil, whether it is a value or a lambda" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 2, which has defaults in the response" do
      let(:version) { "2" }

      let(:params) do
        {
          showcase: {
            example1: nil,
            example2: nil,
            example3: nil,
            example4: nil
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            example1: "Example 1",
            example2: "Example 2",
            example3: "Example 3",
            example4: "Example 4"
          }
        }
      end

      it "accepts nil in place of every attribute" do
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

      it "puts a default in place of nil, whether it is a value or a lambda" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 3, which gives required a message of its own" do
      let(:version) { "3" }

      context "when data is valid" do
        let(:params) do
          {
            showcase: {
              example1: "Value 1",
              example2: "Value 2"
            }
          }
        end

        let(:expected_data) do
          {
            showcase: {
              example1: "Value 1",
              example2: "Value 2"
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

        it "returns the values as they were sent" do
          expect(perform.data).to match(expected_data)
        end
      end

      context "when data is invalid with string message" do
        let(:params) do
          {
            showcase: {
              example1: nil,
              example2: "Value 2"
            }
          }
        end

        it "raises error with custom string message", :aggregate_failures do
          expect { perform }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to include("Example1 is required")
            end
          )
        end
      end

      context "when data is invalid with lambda message" do
        let(:params) do
          {
            showcase: {
              example1: "Value 1",
              example2: nil
            }
          }
        end

        it "raises error with custom lambda message", :aggregate_failures do
          expect { perform }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to include("example2 cannot be blank")
            end
          )
        end
      end
    end
  end
end
