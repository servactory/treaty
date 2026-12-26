# frozen_string_literal: true

RSpec.describe Movies::ShowTreaty do
  subject(:perform) { described_class.call!(inventory:, version:, params:) }

  include_context "with frozen time"

  let(:inventory) { Treaty::Action::Inventory::Collection.new }

  it_behaves_like "check treaty class info",
                  versions: [
                    {
                      version: "1",
                      segments: [1],
                      default: false,
                      summary: "Show movie details",
                      deprecated: false,
                      executor: {
                        executor: Movies::V1::ShowService,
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
                          movie: {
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
                          }
                        }
                      }
                    },
                    {
                      version: "2",
                      segments: [2],
                      default: false,
                      summary: "Added cast and memorable scenes",
                      deprecated: false,
                      executor: {
                        executor: "Movies::Stable::ShowService",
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
                          include_cast: {
                            type: :boolean,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {}
                          },
                          include_scenes: {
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
                          movie: {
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
                                  role_type: {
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
                              scenes: {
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
                                  location: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  duration: {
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
                      }
                    },
                    {
                      version: "3",
                      segments: [3],
                      default: true,
                      summary: "Added soundtrack and trivia",
                      deprecated: false,
                      executor: {
                        executor: "movies/stable/show_service",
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
                              api_key: {
                                type: :string,
                                options: {
                                  required: { is: true, message: "API key is required for authentication" }
                                },
                                attributes: {}
                              }
                            }
                          },
                          id: {
                            type: :string,
                            options: {
                              required: { is: true, message: Proc }
                            },
                            attributes: {}
                          },
                          include_cast: {
                            type: :boolean,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {}
                          },
                          include_scenes: {
                            type: :boolean,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {}
                          },
                          include_soundtrack: {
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
                          movie: {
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
                                  required: { is: true, message: "Genre must be specified" },
                                  inclusion: { in: %w[action comedy drama horror sci-fi thriller crime], message: nil }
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
                                  required: { is: true, message: Proc }
                                },
                                attributes: {}
                              },
                              rating: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil },
                                  inclusion: {
                                    in: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
                                    message: Proc
                                  }
                                },
                                attributes: {}
                              },
                              cult_classic: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              contains_violence: {
                                type: :boolean,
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
                                  role_type: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil },
                                      inclusion: {
                                        in: %w[lead supporting cameo protagonist],
                                        message: Proc
                                      }
                                    },
                                    attributes: {}
                                  },
                                  lead_role: {
                                    type: :boolean,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  screen_time: {
                                    type: :integer,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              scenes: {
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
                                  location: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  duration: {
                                    type: :integer,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  iconic: {
                                    type: :boolean,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              soundtrack: {
                                type: :object,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  tracks: {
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
                                      artist: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil }
                                        },
                                        attributes: {}
                                      },
                                      source: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil },
                                          as: { is: :album, message: nil }
                                        },
                                        attributes: {}
                                      },
                                      year: {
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
                                  cannes_awards: {
                                    type: :integer,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              trivia: {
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
                              production: {
                                type: :object,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  studio: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  director: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  budget: {
                                    type: :integer,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  revenue: {
                                    type: :integer,
                                    options: {
                                      required: { is: false, message: nil },
                                      as: { is: :box_office, message: nil }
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
        movie: {
          id: movie_id,
          title: "Pulp Fiction",
          year: 1994,
          genre: "crime",
          runtime: 154,
          plot: "Interconnected criminal stories",
          rating: 9,
          cult_classic: true,
          contains_violence: true,
          cast: [
            {
              actor: "John Travolta",
              character: "Vincent Vega",
              role_type: "protagonist",
              lead_role: true,
              screen_time: 45
            },
            {
              actor: "Uma Thurman",
              character: "Mia Wallace",
              role_type: "supporting",
              lead_role: true,
              screen_time: 30
            },
            {
              actor: "Samuel L. Jackson",
              character: "Jules Winnfield",
              role_type: "protagonist",
              lead_role: true,
              screen_time: 50
            }
          ],
          scenes: [
            { title: "Jack Rabbit Slims", location: "Restaurant", duration: 12, iconic: true },
            { title: "Ezekiel 25:17", location: "Apartment", duration: 5, iconic: true }
          ],
          soundtrack: {
            tracks: [
              { title: "Misirlou", artist: "Dick Dale", album: "Single", year: 1962 },
              { title: "Girl You'll Be a Woman Soon", artist: "Urge Overkill", album: "Saturation", year: 1993 }
            ]
          },
          awards: { oscars: 1, golden_globes: 1, cannes_awards: 1 },
          trivia: [
            "Won Palme d'Or",
            "Revived John Travolta career",
            "Non-linear narrative structure"
          ],
          production: {
            studio: "Miramax",
            director: "Quentin Tarantino",
            budget: 8_000_000,
            box_office: 213_900_000
          },
          released_at: Time.new(1994, 10, 14),
          updated_at: Time.utc(2025, 1, 15, 10, 30)
        }
      }
    end

    context "with version 1, whose service returns the params instead of a movie" do
      let(:version) { "1" }

      let(:params) do
        {
          id: "movie-123"
        }
      end

      let(:expected_data) { { movie: nil } }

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

    context "with version 2, which returns the cast and the scenes" do
      let(:version) { "2" }

      let(:params) do
        {
          id: "movie-456",
          include_cast: true,
          include_scenes: true
        }
      end

      let(:expected_data) do
        {
          movie: {
            id: "movie-456",
            title: "Pulp Fiction",
            year: 1994,
            genre: "crime",
            runtime: 154,
            plot: "Interconnected criminal stories",
            rating: 9,
            cast: [
              {
                actor: "John Travolta",
                character: "Vincent Vega",
                role_type: "protagonist",
                lead_role: true
              },
              {
                actor: "Uma Thurman",
                character: "Mia Wallace",
                role_type: "supporting",
                lead_role: true
              },
              {
                actor: "Samuel L. Jackson",
                character: "Jules Winnfield",
                role_type: "protagonist",
                lead_role: true
              }
            ],
            scenes: [
              { title: "Jack Rabbit Slims", location: "Restaurant", duration: 12 },
              { title: "Ezekiel 25:17", location: "Apartment", duration: 5 }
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

    context "with version 3, which requires an API key" do
      let(:version) { "3" }

      let(:params) do
        {
          api_key: "secret-key-123",
          id: movie_id,
          include_cast: false,
          include_scenes: true,
          include_soundtrack: true
        }
      end

      let(:movie_id) { "movie-789" }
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
          api_key: "default-key",
          id: movie_id
        }
      end

      let(:movie_id) { "movie-default" }
      let(:expected_data) { data_of_version3 }

      it "uses default version 3", :aggregate_failures do
        expect(perform.version).to eq(Gem::Version.new("3"))
        expect(perform.data).to match(expected_data)
      end
    end
  end

  context "when required data for work is invalid" do
    context "with version 2, which returns the cast and the scenes" do
      let(:version) { "2" }

      describe "because id is missing" do
        let(:params) do
          {}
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

    context "with version 3, which requires an API key" do
      let(:version) { "3" }

      describe "because api_key is missing" do
        let(:params) do
          {
            id: "movie-999"
          }
        end

        it "raises Validation with the message of the contract", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("API key is required for authentication")
              )
            end
          )
        end
      end

      describe "because id is missing" do
        let(:params) do
          {
            api_key: "test-key"
          }
        end

        it "raises Validation with the message of the contract", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Movie id must be provided")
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
          id: "movie-999"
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
