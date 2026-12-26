# frozen_string_literal: true

RSpec.describe Languages::IndexTreaty do
  subject(:perform) { described_class.call!(inventory:, version:, params:) }

  let(:inventory) { Treaty::Action::Inventory::Collection.new }

  it_behaves_like "check treaty class info",
                  versions: [
                    {
                      version: "1",
                      segments: [1],
                      default: false,
                      summary: "List Ruby language features",
                      deprecated: false,
                      executor: {
                        executor: Languages::V1::IndexService,
                        method: :call
                      },
                      request: {
                        attributes: {
                          filters: {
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
                              category: {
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
                          features: {
                            type: :array,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {
                              _self: {
                                type: :object,
                                options: {
                                  type: { is: Hash, message: nil },
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          },
                          meta: {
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
                      summary: "Added version filter and gems",
                      deprecated: false,
                      executor: {
                        executor: Languages::Stable::IndexService,
                        method: :call
                      },
                      request: {
                        attributes: {
                          filters: {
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
                              category: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              version: {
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
                          features: {
                            type: :array,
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
                              gems: {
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
                          meta: {
                            type: :object,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {
                              count: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              page: {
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
                      version: "3",
                      segments: [3],
                      default: true,
                      summary: "Added paradigm and statistics",
                      deprecated: false,
                      executor: {
                        executor: "languages/stable/index_service",
                        method: :call
                      },
                      request: {
                        attributes: {
                          filters: {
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
                              category: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              version: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              paradigm: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  inclusion: { in: %w[functional imperative object-oriented], message: nil }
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
                          features: {
                            type: :array,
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
                              gems: {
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
                              },
                              statistics: {
                                type: :object,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  usage_count: {
                                    type: :integer,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  popularity_score: {
                                    type: :integer,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              introduced_at: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          },
                          meta: {
                            type: :object,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {
                              count: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              page: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              limit: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil },
                                  default: { is: 20, message: nil }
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
        features: [
          {
            id: a_uuid,
            name: "Blocks",
            category: "syntax",
            paradigm: "functional",
            description: "Anonymous code blocks",
            gems: %w[rspec sinatra],
            statistics: { usage_count: 1500, popularity_score: 95 },
            introduced_at: Time.new(2004, 12, 25)
          },
          {
            id: a_uuid,
            name: "Lambdas",
            category: "functional",
            paradigm: "functional",
            description: "Anonymous functions with strict arity",
            gems: %w[dry-rb],
            statistics: { usage_count: 800, popularity_score: 85 },
            introduced_at: Time.new(2004, 12, 25)
          }
        ],
        meta: { count: 2, page: 1, limit: 20 }
      }
    end

    context "with version 1, which does not describe its features" do
      let(:version) { "1" }

      let(:params) do
        {}
      end

      let(:expected_data) { { features: nil, meta: nil } }

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 200, version: Gem::Version.new("1"))
      end

      it "returns nil for the fields that the service left out" do
        expect(perform.data).to match(expected_data)
      end

      it "answers with the status 200" do
        expect(perform.status).to eq(200)
      end

      it "runs version 1" do
        expect(perform.version).to eq(Gem::Version.new("1"))
      end
    end

    context "with version 2, which describes the features" do
      let(:version) { "2" }

      let(:params) do
        {
          filters: {
            name: "Blocks",
            category: "syntax"
          }
        }
      end

      let(:expected_data) do
        {
          features: [
            {
              id: a_uuid,
              name: "Blocks",
              category: "syntax",
              description: "Anonymous code blocks",
              gems: %w[rspec sinatra]
            },
            {
              id: a_uuid,
              name: "Lambdas",
              category: "functional",
              description: "Anonymous functions with strict arity",
              gems: %w[dry-rb]
            }
          ],
          meta: { count: 2, page: 1 }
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

    context "with version 3, which adds the paradigm and the statistics" do
      let(:version) { "3" }

      let(:params) do
        {
          filters: {
            name: "Lambdas",
            paradigm: "functional"
          }
        }
      end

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
        {}
      end

      let(:expected_data) { data_of_version3 }

      it "uses default version 3", :aggregate_failures do
        expect(perform.version).to eq(Gem::Version.new("3"))
        expect(perform.data).to match(expected_data)
      end
    end
  end

  context "when required data for work is invalid" do
    context "with version 3, which adds the paradigm and the statistics" do
      let(:version) { "3" }

      describe "because paradigm value is not in allowed list" do
        let(:params) do
          {
            filters: {
              paradigm: "invalid-paradigm"
            }
          }
        end

        it "raises Validation that names the attribute and the allowed values", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq(
                  "Attribute 'filters.paradigm' must be one of: " \
                  "functional, imperative, object-oriented. Got: 'invalid-paradigm'"
                )
              )
            end
          )
        end
      end
    end

    describe "because version is unknown" do
      let(:version) { "999" }

      let(:params) do
        {}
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
