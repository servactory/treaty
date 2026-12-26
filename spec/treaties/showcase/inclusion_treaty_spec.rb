# frozen_string_literal: true

RSpec.describe Showcase::InclusionTreaty do
  subject(:perform) { described_class.call!(inventory:, version:, params:) }

  let(:inventory) { Treaty::Action::Inventory::Collection.new }

  it_behaves_like "check treaty class info",
                  versions: [
                    {
                      version: "1",
                      segments: [1],
                      default: false,
                      summary: "Showing inclusion option with simple mode in request",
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
                                  inclusion: { in: %w[option1 option2 option3], message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  inclusion: { in: %w[alpha beta gamma], message: nil }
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
                      summary: "Showing inclusion option with advanced mode in request",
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
                                  inclusion: { in: %w[option1 option2 option3], message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  inclusion: { in: %w[alpha beta gamma], message: nil }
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
                      version: "3",
                      segments: [3],
                      default: false,
                      summary: "Showing inclusion option in response",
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
                                  inclusion: { in: %w[option1 option2 option3], message: nil }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  inclusion: { in: %w[alpha beta gamma], message: nil }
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
                      summary: "Showing custom message with inclusion option",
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
                                  inclusion: { in: %w[option1 option2 option3], message: "Invalid option selected" }
                                },
                                attributes: {}
                              },
                              example2: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  inclusion: { in: %w[alpha beta gamma], message: Proc }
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
    context "with version 1, which checks the request against lists" do
      let(:version) { "1" }

      let(:params) do
        {
          showcase: {
            example1: "option1",
            example2: "alpha"
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            example1: "option1",
            example2: "alpha"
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

      it "returns the values as they were sent" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 2, which writes inclusion in the full form" do
      let(:version) { "2" }

      let(:params) do
        {
          showcase: {
            example1: "option2",
            example2: "beta"
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            example1: "option2",
            example2: "beta"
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

      it "returns the values as they were sent" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 3, which checks the response against lists" do
      let(:version) { "3" }

      let(:params) do
        {
          showcase: {
            example1: "option3",
            example2: "gamma"
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            example1: "option3",
            example2: "gamma"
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

    context "with version 4, which gives inclusion a message of its own" do
      let(:version) { "4" }

      context "when data is valid" do
        let(:params) do
          {
            showcase: {
              example1: "option1",
              example2: "alpha"
            }
          }
        end

        let(:expected_data) do
          {
            showcase: {
              example1: "option1",
              example2: "alpha"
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

        it "returns the values as they were sent" do
          expect(perform.data).to match(expected_data)
        end
      end

      context "when data is invalid with string message" do
        let(:params) do
          {
            showcase: {
              example1: "invalid",
              example2: "alpha"
            }
          }
        end

        it "raises error with custom string message", :aggregate_failures do
          expect { perform }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to include("Invalid option selected")
            end
          )
        end
      end

      context "when data is invalid with lambda message" do
        let(:params) do
          {
            showcase: {
              example1: "option1",
              example2: "invalid"
            }
          }
        end

        it "raises error with custom lambda message", :aggregate_failures do
          expect { perform }.to(
            raise_error(Treaty::Exceptions::Validation) do |exception|
              expect(exception.message).to include("example2 must be one of: alpha, beta, gamma")
            end
          )
        end
      end
    end
  end
end
