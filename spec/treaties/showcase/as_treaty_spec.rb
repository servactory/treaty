# frozen_string_literal: true

RSpec.describe Showcase::AsTreaty do
  subject(:perform) { described_class.call!(inventory:, version:, params:) }

  let(:inventory) { Treaty::Action::Inventory::Collection.new }

  it_behaves_like "check treaty class info",
                  versions: [
                    {
                      version: "1",
                      segments: [1],
                      default: false,
                      summary: "Showing as option in request",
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
                              user_name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  as: { is: :name, message: nil }
                                },
                                attributes: {}
                              },
                              user_email: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  as: { is: :email, message: nil }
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
                              name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              email: {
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
                      summary: "Showing as option in response",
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
                              name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              email: {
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
                              name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  as: { is: :user_name, message: nil }
                                },
                                attributes: {}
                              },
                              email: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  as: { is: :user_email, message: nil }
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
    context "with version 1, which renames attributes of the request" do
      let(:version) { "1" }

      let(:params) do
        {
          showcase: {
            user_name: "John Doe",
            user_email: "john@example.com"
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            name: "John Doe",
            email: "john@example.com"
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

      it "passes user_name and user_email to the service as name and email" do
        expect(perform.data).to match(expected_data)
      end
    end

    context "with version 2, which renames attributes of the response" do
      let(:version) { "2" }

      let(:params) do
        {
          showcase: {
            name: "Jane Smith",
            email: "jane@example.com"
          }
        }
      end

      let(:expected_data) do
        {
          showcase: {
            user_name: "Jane Smith",
            user_email: "jane@example.com"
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

      it "returns name and email as user_name and user_email" do
        expect(perform.data).to match(expected_data)
      end
    end
  end
end
