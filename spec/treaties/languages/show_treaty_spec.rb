# frozen_string_literal: true

RSpec.describe Languages::ShowTreaty do
  subject(:perform) { described_class.call!(inventory:, version:, params:) }

  include_context "with frozen time"

  let(:inventory) { Treaty::Action::Inventory::Collection.new }

  it_behaves_like "check treaty class info",
                  versions: [
                    {
                      version: "1.0.0",
                      segments: [1, 0, 0],
                      default: false,
                      summary: "Show Ruby feature details",
                      deprecated: true,
                      executor: {
                        executor: Languages::V1::ShowService,
                        method: :call
                      },
                      request: {
                        attributes: {
                          id: {
                            type: :string,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {}
                          }
                        }
                      },
                      response: {
                        status: 200,
                        attributes: {
                          feature: {
                            type: :object,
                            options: {
                              type: { is: Hash, message: nil },
                              required: { is: false, message: nil }
                            },
                            attributes: {}
                          }
                        }
                      }
                    },
                    {
                      version: "2",
                      segments: [2],
                      default: false,
                      summary: "Added usage examples",
                      deprecated: false,
                      executor: {
                        executor: "Languages::Stable::ShowService",
                        method: :call
                      },
                      request: {
                        attributes: {
                          id: {
                            type: :string,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {}
                          },
                          include_examples: {
                            type: :boolean,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {}
                          }
                        }
                      },
                      response: {
                        status: 200,
                        attributes: {
                          feature: {
                            type: :object,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {
                              id: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              category: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              description: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              syntax: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              examples: {
                                type: :array,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  title: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  code: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  explanation: {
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
                      }
                    },
                    {
                      version: "3",
                      segments: [3],
                      default: true,
                      summary: "Added gems and frameworks",
                      deprecated: false,
                      executor: {
                        executor: "languages/stable/show_service",
                        method: :call
                      },
                      request: {
                        attributes: {
                          _self: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              detailed: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          },
                          id: {
                            type: :string,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {}
                          },
                          include_examples: {
                            type: :boolean,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {}
                          }
                        }
                      },
                      response: {
                        status: 200,
                        attributes: {
                          feature: {
                            type: :object,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {
                              id: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              name: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              category: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              paradigm: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              description: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              syntax: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              experimental: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              examples: {
                                type: :array,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  title: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  code: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  explanation: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  complexity_level: {
                                    type: :integer,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              ecosystem: {
                                type: :object,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  gems: {
                                    type: :array,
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
                                      purpose: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil }
                                        },
                                        attributes: {}
                                      },
                                      repo_url: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil },
                                          as: { is: :repository, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  },
                                  frameworks: {
                                    type: :array,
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
                                      popular: {
                                        type: :boolean,
                                        options: {
                                          required: { is: false, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  },
                                  tools: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      _self: {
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
                              introduced_at: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              updated_at: {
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
                    }
                  ]

  context "when required data for work is valid" do
    let(:data_of_version3) do
      {
        feature: {
          id: feature_id,
          name: "Blocks",
          category: "syntax",
          paradigm: "functional",
          description: "Anonymous code blocks with yield",
          syntax: "{ |x| x * 2 }",
          experimental: false,
          examples: [
            {
              title: "Simple block",
              code: "[1, 2, 3].each { |n| puts n }",
              explanation: "Iterate over array",
              complexity_level: 1
            },
            {
              title: "Block with multiple params",
              code: "hash.each { |k, v| puts k }",
              explanation: "Iterate over hash",
              complexity_level: 2
            }
          ],
          ecosystem: {
            gems: [
              { name: "rspec", purpose: "Testing framework", repository: "https://github.com/rspec/rspec" },
              { name: "sinatra", purpose: "Web framework", repository: "https://github.com/sinatra/sinatra" }
            ],
            frameworks: [
              { name: "Rails", popular: true },
              { name: "Hanami", popular: false }
            ],
            tools: %w[rubocop reek]
          },
          introduced_at: Time.new(2004, 12, 25),
          updated_at: Time.utc(2025, 1, 15, 10, 30)
        }
      }
    end

    context "with version 2, which returns examples" do
      let(:version) { "2" }

      let(:params) do
        {
          id: "feature-456",
          include_examples: true
        }
      end

      let(:expected_data) do
        {
          feature: {
            id: "feature-456",
            name: "Blocks",
            category: "syntax",
            description: "Anonymous code blocks with yield",
            syntax: "{ |x| x * 2 }",
            examples: [
              {
                title: "Simple block",
                code: "[1, 2, 3].each { |n| puts n }",
                explanation: "Iterate over array"
              },
              {
                title: "Block with multiple params",
                code: "hash.each { |k, v| puts k }",
                explanation: "Iterate over hash"
              }
            ]
          }
        }
      end

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 200, version: Gem::Version.new("2"))
      end

      it "returns the declared fields of what the service returned" do
        expect(perform.data).to match(expected_data)
      end

      it "answers with the status 200" do
        expect(perform.status).to eq(200)
      end

      it "runs version 2" do
        expect(perform.version).to eq(Gem::Version.new("2"))
      end
    end

    context "with version 3, which adds the ecosystem" do
      let(:version) { "3" }

      let(:params) do
        {
          detailed: true,
          id: feature_id,
          include_examples: false
        }
      end

      let(:feature_id) { "feature-789" }
      let(:expected_data) { data_of_version3 }

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 200, version: Gem::Version.new("3"))
      end

      it "returns the declared fields of what the service returned" do
        expect(perform.data).to match(expected_data)
      end

      it "answers with the status 200" do
        expect(perform.status).to eq(200)
      end

      it "runs version 3" do
        expect(perform.version).to eq(Gem::Version.new("3"))
      end
    end

    describe "when version was not specified" do
      let(:version) { "" }

      let(:params) do
        {
          id: feature_id
        }
      end

      let(:feature_id) { "feature-default" }
      let(:expected_data) { data_of_version3 }

      it "uses default version 3", :aggregate_failures do
        expect(perform.version).to eq(Gem::Version.new("3"))
        expect(perform.data).to match(expected_data)
      end
    end
  end

  context "when required data for work is invalid" do
    context "with version 1, which is deprecated" do
      let(:version) { "1" }

      describe "because the version is deprecated, whatever is wrong with the params" do
        let(:params) do
          {}
        end

        it "raises Deprecated that names the version", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Deprecated)
              expect(exception.message).to(
                eq("Version 1.0.0 is deprecated and cannot be used")
              )
            end
          )
        end
      end
    end

    context "with version 2, which returns examples" do
      let(:version) { "2" }

      describe "because id is missing" do
        let(:params) do
          {
            include_examples: true
          }
        end

        it "raises Validation that names the missing attribute", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'id' is required but was not provided or is empty")
              )
            end
          )
        end
      end
    end

    context "with version 3, which adds the ecosystem" do
      let(:version) { "3" }

      describe "because id is missing" do
        let(:params) do
          {
            detailed: false
          }
        end

        it "raises Validation that names the missing attribute", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'id' is required but was not provided or is empty")
              )
            end
          )
        end
      end
    end

    describe "because version is unknown" do
      let(:version) { "999" }

      let(:params) do
        {
          id: "feature-999"
        }
      end

      it "raises VersionNotFound that names the version", :aggregate_failures do
        expect { perform }.to(
          raise_error do |exception|
            expect(exception).to be_a(Treaty::Exceptions::VersionNotFound)
            expect(exception.message).to eq("Version 999 not found in treaty definition")
          end
        )
      end
    end
  end
end
