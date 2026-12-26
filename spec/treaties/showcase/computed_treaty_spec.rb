# frozen_string_literal: true

RSpec.describe Showcase::ComputedTreaty do
  subject(:perform) { described_class.call!(inventory:, version:, params:) }

  let(:inventory) { Treaty::Action::Inventory::Collection.new }

  it_behaves_like "check treaty class info",
                  versions: [
                    {
                      version: "1",
                      segments: [1],
                      default: false,
                      summary: "Showing computed option in request",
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
                              first_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              last_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              full_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  computed: { is: Proc, message: nil }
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
                              first_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              last_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              full_name: {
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
                      summary: "Showing computed option in response",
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
                              first_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              last_name: {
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
                              first_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              last_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              full_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  computed: { is: Proc, message: nil }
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
                      summary: "Showing computed option with advanced mode in request",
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
                              first_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              last_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              full_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  computed: { is: Proc, message: nil }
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
                              first_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              last_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              full_name: {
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
                      summary: "Showing custom message with computed option",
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
                              first_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              last_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              full_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  computed: { is: Proc, message: "Failed to compute full name" }
                                },
                                attributes: {}
                              },
                              initials: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  computed: { is: Proc, message: Proc }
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
                              first_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              last_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              full_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              initials: {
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
    context "with version 1, which computes an attribute of the request" do
      let(:version) { "1" }

      let(:params) do
        {
          showcase: {
            first_name: "John",
            last_name: "Doe",
            full_name: nil
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            first_name: "John",
            last_name: "Doe",
            full_name: "John Doe"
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

      it "fills in the full name from the first and the last one" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 2, which computes an attribute of the response" do
      let(:version) { "2" }

      let(:params) do
        {
          showcase: {
            first_name: "Jane",
            last_name: "Smith"
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            first_name: "Jane",
            last_name: "Smith",
            full_name: "Jane Smith"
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

      it "fills in the full name from the first and the last one" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 3, which writes computed in the full form" do
      let(:version) { "3" }

      let(:params) do
        {
          showcase: {
            first_name: "Bob",
            last_name: "Wilson",
            full_name: nil
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            first_name: "Bob",
            last_name: "Wilson",
            full_name: "Bob Wilson"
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

      it "fills in the full name from the first and the last one" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 4, which gives computed a message of its own" do
      let(:version) { "4" }

      context "when data is valid" do
        let(:params) do
          {
            showcase: {
              first_name: "Alice",
              last_name: "Brown",
              full_name: nil,
              initials: nil
            }
          }
        end

        let(:expected_data) do
          {
            showcase: {
              first_name: "Alice",
              last_name: "Brown",
              full_name: "Alice Brown",
              initials: "AB"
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

        it "fills in the full name and the initials" do
          expect(perform.data).to match(expected_data)
        end
      end
    end
  end
end
