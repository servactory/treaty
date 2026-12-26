# frozen_string_literal: true

RSpec.describe Movies::IndexTreaty do
  subject(:perform) { described_class.call!(inventory:, version:, params:) }

  let(:inventory) { Treaty::Action::Inventory::Collection.new }

  it_behaves_like "check treaty class info",
                  versions: [
                    {
                      version: "1.0.0.rc1",
                      segments: [1, 0, 0, "rc", 1],
                      default: false,
                      summary: "List of movies",
                      deprecated: false,
                      executor: {
                        executor: Movies::V1::IndexService,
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
                              year: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              rating: {
                                type: :integer,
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
                          movies: {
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
                      summary: "Added genre filter and details",
                      deprecated: false,
                      executor: {
                        executor: Movies::Stable::IndexService,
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
                              title: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              year: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              genre: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  inclusion: { in: %w[crime thriller action drama western], message: nil }
                                },
                                attributes: {}
                              },
                              min_rating: {
                                type: :integer,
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
                          movies: {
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
                              title: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              year: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              genre: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              runtime: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              plot: {
                                type: :string,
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
                              total_pages: {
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
                      summary: "Added cast and awards",
                      deprecated: false,
                      executor: {
                        executor: Proc,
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
                              title: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              year: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              genre: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  inclusion: { in: %w[crime thriller action drama western], message: nil }
                                },
                                attributes: {}
                              },
                              min_rating: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              include_cast: {
                                type: :boolean,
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
                          movies: {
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
                              title: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              year: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              genre: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              runtime: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              plot: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              rating: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              cast: {
                                type: :array,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  actor: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  character: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  lead_role: {
                                    type: :boolean,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              awards: {
                                type: :object,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  oscars: {
                                    type: :integer,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  golden_globes: {
                                    type: :integer,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  baftas: {
                                    type: :integer,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              released_at: {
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
                              total_pages: {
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
                                  default: { is: 15, message: nil }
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
    context "with version 1.0.0.rc1, which does not describe its movies" do
      let(:version) { "1.0.0.rc1" }

      let(:params) do
        {
          filters: {
            year: 1994,
            rating: 9
          }
        }
      end

      let(:expected_data) { { movies: nil, meta: nil } }

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 200, version: Gem::Version.new("1.0.0.rc1"))
      end

      it "returns nil for the fields that the service left out" do
        expect(perform.data).to match(expected_data)
      end

      it "answers with the status 200" do
        expect(perform.status).to eq(200)
      end

      it "runs version 1.0.0.rc1" do
        expect(perform.version).to eq(Gem::Version.new("1.0.0.rc1"))
      end
    end

    context "with version 2, which describes the movies" do
      let(:version) { "2" }

      let(:params) do
        {
          filters: {
            title: "Pulp Fiction",
            genre: "crime",
            min_rating: 8
          }
        }
      end

      let(:expected_data) do
        {
          movies: [
            {
              id: a_uuid,
              title: "Pulp Fiction",
              year: 1994,
              genre: "crime",
              runtime: 154,
              plot: "Interconnected criminal stories"
            },
            {
              id: a_uuid,
              title: "Kill Bill Vol. 1",
              year: 2003,
              genre: "action",
              runtime: 111,
              plot: "Bride seeks revenge"
            }
          ],
          meta: { count: 2, page: 1, total_pages: 1 }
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

    context "with version 3, whose service is a lambda" do
      let(:version) { "3" }

      let(:params) do
        {
          filters: {
            genre: "action",
            include_cast: true
          }
        }
      end

      let(:expected_data) { { movies: nil, meta: nil } }

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 200, version: Gem::Version.new("3"))
      end

      it "returns nil for the fields that the service left out" do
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

      let(:expected_data) { { movies: nil, meta: nil } }

      it "uses default version 3", :aggregate_failures do
        expect(perform.version).to eq(Gem::Version.new("3"))
        expect(perform.data).to match(expected_data)
      end
    end
  end

  context "when required data for work is invalid" do
    context "with version 2, which describes the movies" do
      let(:version) { "2" }

      describe "because genre is not in allowed list" do
        let(:params) do
          {
            filters: {
              genre: "comedy"
            }
          }
        end

        it "raises Validation that names the attribute and the allowed values", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'filters.genre' must be one of: crime, thriller, action, drama, western. Got: 'comedy'")
              )
            end
          )
        end
      end
    end

    context "with version 3, whose service is a lambda" do
      let(:version) { "3" }

      describe "because genre is not in allowed list" do
        let(:params) do
          {
            filters: {
              genre: "horror"
            }
          }
        end

        it "raises Validation that names the attribute and the allowed values", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'filters.genre' must be one of: crime, thriller, action, drama, western. Got: 'horror'")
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
