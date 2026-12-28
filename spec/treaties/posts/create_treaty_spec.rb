# frozen_string_literal: true

RSpec.describe Posts::CreateTreaty do
  subject(:perform) { described_class.call!(inventory:, version:, params:) }

  include_context "with frozen time"

  let(:inventory) { Treaty::Action::Inventory::Collection.new }

  it_behaves_like "check treaty class info",
                  versions: [
                    {
                      version: "1",
                      segments: [1],
                      default: false,
                      summary: "The first version of the contract for creating a post",
                      deprecated: false,
                      executor: {
                        executor: Posts::V1::CreateService,
                        method: :call
                      },
                      request: {
                        attributes: {
                          post: {
                            type: :object,
                            options: {
                              type: { is: Hash, message: nil },
                              required: { is: true, message: nil }
                            },
                            attributes: {}
                          }
                        }
                      },
                      response: {
                        status: 201,
                        attributes: {
                          post: {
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
                      summary: "Added middle name to expand post data",
                      deprecated: false,
                      executor: {
                        executor: "Posts::Stable::CreateService",
                        method: :call
                      },
                      request: {
                        attributes: {
                          post: {
                            type: :object,
                            options: {
                              required: { is: false, message: nil }
                            },
                            attributes: {
                              title: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              },
                              summary: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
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
                              content: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      },
                      response: {
                        status: 201,
                        attributes: {
                          post: {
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
                              summary: {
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
                              content: {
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
                      summary: "Added author and socials to expand post data",
                      deprecated: false,
                      executor: {
                        executor: "posts/stable/create_service",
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
                              signature: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          },
                          post: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              title: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil },
                                  transform: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              summary: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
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
                              content: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              },
                              published: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
                                type: :array,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  _self: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil },
                                      transform: { is: Proc, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              author: {
                                type: :object,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {
                                  name: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          inclusion: { in: %w[twitter linkedin github], message: nil }
                                        },
                                        attributes: {}
                                      },
                                      handle: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          as: { is: :value, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              }
                            }
                          }
                        }
                      },
                      response: {
                        status: 201,
                        attributes: {
                          post: {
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
                              summary: {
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
                              content: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              published: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              featured: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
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
                              author: {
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
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil }
                                        },
                                        attributes: {}
                                      },
                                      value: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil },
                                          as: { is: :handle, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              },
                              rating: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              views: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              created_at: {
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
                    },
                    {
                      version: "4",
                      segments: [4],
                      default: false,
                      summary: "Demonstrates type casting functionality",
                      deprecated: false,
                      executor: {
                        executor: "posts/stable/create_service",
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
                              signature: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          },
                          post: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              title: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil },
                                  transform: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              summary: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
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
                              content: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              },
                              published: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              published_at: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :datetime, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
                                type: :array,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  _self: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil },
                                      transform: { is: Proc, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              author: {
                                type: :object,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {
                                  name: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          inclusion: { in: %w[twitter linkedin github], message: nil }
                                        },
                                        attributes: {}
                                      },
                                      handle: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          as: { is: :value, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              }
                            }
                          }
                        }
                      },
                      response: {
                        status: 201,
                        attributes: {
                          post: {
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
                              summary: {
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
                              content: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              published: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              featured: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              published_at: {
                                type: :datetime,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :string, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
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
                              author: {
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
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil }
                                        },
                                        attributes: {}
                                      },
                                      value: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil },
                                          as: { is: :handle, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              },
                              rating: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              views: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              created_at: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :integer, message: nil }
                                },
                                attributes: {}
                              },
                              updated_at: {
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
                      version: "5",
                      segments: [5],
                      default: false,
                      summary: "Demonstrates date, time, and datetime types with casting",
                      deprecated: false,
                      executor: {
                        executor: "posts/stable/create_service",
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
                              signature: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          },
                          post: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              title: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil },
                                  transform: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              summary: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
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
                              content: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              },
                              published: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              published_on: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :date, message: nil }
                                },
                                attributes: {}
                              },
                              scheduled_at: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :time, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
                                type: :array,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  _self: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil },
                                      transform: { is: Proc, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              author: {
                                type: :object,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {
                                  name: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          inclusion: { in: %w[twitter linkedin github], message: nil }
                                        },
                                        attributes: {}
                                      },
                                      handle: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          as: { is: :value, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              }
                            }
                          }
                        }
                      },
                      response: {
                        status: 201,
                        attributes: {
                          post: {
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
                              summary: {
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
                              content: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              published: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              featured: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              published_on: {
                                type: :date,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :string, message: nil }
                                },
                                attributes: {}
                              },
                              scheduled_at: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :integer, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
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
                              author: {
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
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil }
                                        },
                                        attributes: {}
                                      },
                                      value: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil },
                                          as: { is: :handle, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              },
                              rating: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              views: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              created_at: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :string, message: nil }
                                },
                                attributes: {}
                              },
                              updated_at: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :integer, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      }
                    },
                    {
                      version: "6",
                      segments: [6],
                      default: false,
                      summary: "Demonstrates conditional attributes with if option",
                      deprecated: false,
                      executor: {
                        executor: "posts/stable/create_service",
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
                              signature: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          },
                          post: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              title: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil },
                                  transform: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              summary: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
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
                              content: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              },
                              status: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  inclusion: { in: %w[draft published archived], message: nil },
                                  default: { is: "draft", message: nil }
                                },
                                attributes: {}
                              },
                              published_at: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :datetime, message: nil },
                                  if: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
                                type: :array,
                                options: {
                                  required: { is: false, message: nil },
                                  if: { is: Proc, message: nil }
                                },
                                attributes: {
                                  _self: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil },
                                      transform: { is: Proc, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              draft_notes: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  if: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              author: {
                                type: :object,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {
                                  name: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          inclusion: { in: %w[twitter linkedin github], message: nil }
                                        },
                                        attributes: {}
                                      },
                                      handle: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          as: { is: :value, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              }
                            }
                          }
                        }
                      },
                      response: {
                        status: 201,
                        attributes: {
                          post: {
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
                              summary: {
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
                              content: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              status: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              featured: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              published_at: {
                                type: :datetime,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :string, message: nil },
                                  if: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
                                type: :array,
                                options: {
                                  required: { is: false, message: nil },
                                  if: { is: Proc, message: nil }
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
                              draft_notes: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  if: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              author: {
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
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil }
                                        },
                                        attributes: {}
                                      },
                                      value: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil },
                                          as: { is: :handle, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              },
                              rating: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil },
                                  if: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              views: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil },
                                  if: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              created_at: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :string, message: nil }
                                },
                                attributes: {}
                              },
                              updated_at: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :integer, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      }
                    },
                    {
                      version: "7",
                      segments: [7],
                      default: false,
                      summary: "Demonstrates conditional attributes with unless option",
                      deprecated: false,
                      executor: {
                        executor: "posts/stable/create_service",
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
                              signature: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          },
                          post: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              title: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil },
                                  transform: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              summary: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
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
                              content: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              },
                              visibility: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  inclusion: { in: %w[public private internal], message: nil },
                                  default: { is: "public", message: nil }
                                },
                                attributes: {}
                              },
                              password: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  unless: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
                                type: :array,
                                options: {
                                  required: { is: false, message: nil },
                                  unless: { is: Proc, message: nil }
                                },
                                attributes: {
                                  _self: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil },
                                      transform: { is: Proc, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              meta_description: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  unless: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              author: {
                                type: :object,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {
                                  name: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          inclusion: { in: %w[twitter linkedin github], message: nil }
                                        },
                                        attributes: {}
                                      },
                                      handle: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          as: { is: :value, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              }
                            }
                          }
                        }
                      },
                      response: {
                        status: 201,
                        attributes: {
                          post: {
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
                              summary: {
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
                              content: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              visibility: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              featured: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
                                type: :array,
                                options: {
                                  required: { is: false, message: nil },
                                  unless: { is: Proc, message: nil }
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
                              meta_description: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  unless: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              author: {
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
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil }
                                        },
                                        attributes: {}
                                      },
                                      value: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil },
                                          as: { is: :handle, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              },
                              rating: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil },
                                  unless: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              views: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil },
                                  unless: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              created_at: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :string, message: nil }
                                },
                                attributes: {}
                              },
                              updated_at: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :integer, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          }
                        }
                      }
                    },
                    {
                      version: "8",
                      segments: [8],
                      default: false,
                      summary: "Demonstrates computed attributes",
                      deprecated: false,
                      executor: {
                        executor: "posts/stable/create_service",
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
                              signature: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          },
                          post: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              title: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil },
                                  transform: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              summary: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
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
                              content: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              },
                              published: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
                                type: :array,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  _self: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil },
                                      transform: { is: Proc, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              author: {
                                type: :object,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {
                                  first_name: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  last_name: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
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
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          inclusion: { in: %w[twitter linkedin github], message: nil }
                                        },
                                        attributes: {}
                                      },
                                      handle: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          as: { is: :value, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              },
                              word_count: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil },
                                  computed: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              slug: {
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
                        status: 201,
                        attributes: {
                          post: {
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
                              summary: {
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
                              content: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              published: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              featured: {
                                type: :boolean,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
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
                              author: {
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
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil }
                                        },
                                        attributes: {}
                                      },
                                      value: {
                                        type: :string,
                                        options: {
                                          required: { is: false, message: nil },
                                          as: { is: :handle, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              },
                              slug: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  computed: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              word_count: {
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
                              },
                              views: {
                                type: :integer,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              created_at: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :string, message: nil }
                                },
                                attributes: {}
                              },
                              updated_at: {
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
                      version: "9",
                      segments: [9],
                      default: false,
                      summary: "Demonstrates use_entity for nested structures",
                      deprecated: false,
                      executor: {
                        executor: "posts/stable/create_service",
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
                              signature: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              }
                            }
                          },
                          post: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              title: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil },
                                  transform: { is: Proc, message: nil }
                                },
                                attributes: {}
                              },
                              summary: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              },
                              content: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
                                type: :array,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  _self: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  }
                                }
                              },
                              author: {
                                type: :object,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {
                                  name: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          inclusion: { in: %w[twitter linkedin github], message: nil }
                                        },
                                        attributes: {}
                                      },
                                      handle: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              }
                            }
                          }
                        }
                      },
                      response: {
                        status: 201,
                        attributes: {
                          post: {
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
                              summary: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              content: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              tags: {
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
                              author: {
                                type: :object,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {
                                  name: {
                                    type: :string,
                                    options: {
                                      required: { is: true, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  bio: {
                                    type: :string,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {}
                                  },
                                  socials: {
                                    type: :array,
                                    options: {
                                      required: { is: false, message: nil }
                                    },
                                    attributes: {
                                      provider: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil },
                                          inclusion: { in: %w[twitter linkedin github], message: nil }
                                        },
                                        attributes: {}
                                      },
                                      handle: {
                                        type: :string,
                                        options: {
                                          required: { is: true, message: nil }
                                        },
                                        attributes: {}
                                      }
                                    }
                                  }
                                }
                              },
                              created_at: {
                                type: :time,
                                options: {
                                  required: { is: false, message: nil },
                                  cast: { to: :string, message: nil }
                                },
                                attributes: {}
                              },
                              updated_at: {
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
                    }
                  ]

  context "when required data for work is valid" do
    context "with version 1, which accepts any post" do
      let(:version) { "1" }

      let(:params) do
        {
          post: {
            title: "Title 1",
            summary: "Summary 1"
          }
        }
      end

      let(:expected_data) do
        {
          post: {
            id: a_uuid,
            title: "Title 1",
            summary: "Summary 1"
          }
        }
      end

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 201, version: Gem::Version.new("1"))
      end

      it "returns the post as the service returned it" do
        expect(perform.data).to match(expected_data)
      end

      it "answers with the status 201" do
        expect(perform.status).to eq(201)
      end

      it "runs version 1" do
        expect(perform.version).to eq(Gem::Version.new("1"))
      end
    end

    context "with version 2, which describes the post" do
      let(:version) { "2" }

      let(:params) do
        {
          post: {
            title: "Title 1",
            summary: "Summary 1",
            description: "Description 1",
            content: "..."
          }
        }
      end

      let(:expected_data) do
        {
          post: {
            id: a_uuid,
            title: "Title 1",
            summary: "Summary 1",
            description: "Description 1",
            content: "..."
          }
        }
      end

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 201, version: Gem::Version.new("2"))
      end

      it "returns the declared fields of what the service returned" do
        expect(perform.data).to match(expected_data)
      end

      it "answers with the status 201" do
        expect(perform.status).to eq(201)
      end

      it "runs version 2" do
        expect(perform.version).to eq(Gem::Version.new("2"))
      end

      context "with an empty request" do
        let(:params) { {} }

        let(:expected_data) do
          {
            post: {
              id: a_uuid,
              title: "New Post",
              summary: "Summary",
              description: "Description",
              content: "Content"
            }
          }
        end

        it "accepts the request and returns the declared fields" do
          expect(perform).to have_attributes(data: match(expected_data), status: 201)
        end
      end
    end

    context "with version 3, which adds the author and the tags" do
      let(:version) { "3" }

      let(:params) do
        {
          signature: "...",
          post: {
            title: "Title 1",
            summary: "Summary 1",
            description: "Description 1",
            content: "...",
            published: true,
            tags: %w[tag1 tag2 tag3],
            author: {
              name: "John Doe",
              bio: "...",
              socials: [
                {
                  provider: "twitter",
                  handle: "johndoe"
                }
              ]
            }
          }
        }
      end

      let(:expected_data) do
        {
          post: {
            id: a_uuid,
            title: "Title 1",
            summary: "Summary 1",
            description: "Description 1",
            content: "...",
            published: true,
            featured: nil,
            tags: %w[tag1 tag2 tag3],
            author: {
              name: "John Doe",
              bio: "...",
              socials: [{ provider: "twitter", handle: "johndoe" }]
            },
            rating: 0,
            views: 0,
            created_at: Time.utc(2025, 1, 15, 10, 30),
            updated_at: Time.utc(2025, 1, 15, 10, 30)
          }
        }
      end

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 201, version: Gem::Version.new("3"))
      end

      it "returns the declared fields of what the service returned" do
        expect(perform.data).to match(expected_data)
      end

      it "answers with the status 201" do
        expect(perform.status).to eq(201)
      end

      it "runs version 3" do
        expect(perform.version).to eq(Gem::Version.new("3"))
      end

      context "with transform option applied" do
        let(:params) do
          {
            signature: "...",
            post: {
              title: "  Title With Spaces  ",
              summary: "Summary 1",
              description: "Description 1",
              content: "...",
              published: true,
              tags: %w[TAG1 TAG2 TAG3],
              author: {
                name: "John Doe",
                bio: "...",
                socials: [
                  {
                    provider: "twitter",
                    handle: "johndoe"
                  }
                ]
              }
            }
          }
        end

        it "transforms title by stripping spaces and tags to lowercase" do
          expected_data[:post][:title] = "Title With Spaces"

          expect(perform.data).to match(expected_data)
        end
      end
    end

    context "with version 6, whose fields depend on the status" do
      let(:version) { "6" }

      context "with published post" do
        let(:params) do
          {
            signature: "...",
            post: {
              title: "Title 1",
              summary: "Summary 1",
              content: "Content",
              status: "published",
              published_at: "2024-01-15T10:00:00Z",
              tags: %w[ruby rails],
              author: {
                name: "John Doe",
                bio: "Developer"
              }
            }
          }
        end

        let(:expected_data) do
          {
            post: {
              id: a_uuid,
              title: "Title 1",
              summary: "Summary 1",
              description: "Description",
              content: "Content",
              status: "published",
              featured: nil,
              published_at: "2024-01-15T10:00:00+00:00",
              tags: %w[ruby rails],
              author: { name: "John Doe", bio: "Developer", socials: nil },
              rating: 0,
              views: 0,
              created_at: "2025-01-15T10:30:00Z",
              updated_at: 1_736_937_000
            }
          }
        end

        it "answers with the time, the tags and the statistics" do
          expect(perform).to have_attributes(data: match(expected_data), status: 201, version: Gem::Version.new("6"))
        end
      end

      context "with draft post" do
        let(:params) do
          {
            signature: "...",
            post: {
              title: "Title 1",
              summary: "Summary 1",
              content: "Content",
              status: "draft",
              draft_notes: "Need to review",
              author: {
                name: "John Doe",
                bio: "Developer"
              }
            }
          }
        end

        let(:expected_data) do
          {
            post: {
              id: a_uuid,
              title: "Title 1",
              summary: "Summary 1",
              description: "Description",
              content: "Content",
              status: "draft",
              featured: nil,
              draft_notes: "Need to review",
              author: { name: "John Doe", bio: "Developer", socials: nil },
              created_at: "2025-01-15T10:30:00Z",
              updated_at: 1_736_937_000
            }
          }
        end

        it "answers with the notes, but without the time, the tags and the statistics" do
          expect(perform).to have_attributes(data: match(expected_data), status: 201, version: Gem::Version.new("6"))
        end
      end
    end

    context "with version 7, whose fields depend on the visibility" do
      let(:version) { "7" }

      let(:params) do
        {
          signature: "...",
          post: {
            title: "Title 1",
            summary: "Summary 1",
            content: "Content",
            visibility: "private",
            password: "Secret123",
            author: {
              name: "John Doe",
              bio: "Developer"
            }
          }
        }
      end

      let(:expected_data) do
        {
          post: {
            id: a_uuid,
            title: "Title 1",
            summary: "Summary 1",
            description: "Description",
            content: "Content",
            visibility: "private",
            featured: nil,
            author: { name: "John Doe", bio: "Developer", socials: nil },
            created_at: "2025-01-15T10:30:00Z",
            updated_at: 1_736_937_000
          }
        }
      end

      it "answers without the password of a private post" do
        expect(perform).to have_attributes(data: match(expected_data), status: 201, version: Gem::Version.new("7"))
      end
    end

    context "with version 8, which computes fields" do
      let(:version) { "8" }

      let(:params) do
        {
          signature: "...",
          post: {
            title: "Hello World Post",
            summary: "Summary 1",
            content: "This is a sample content with multiple words",
            author: {
              first_name: "John",
              last_name: "Doe",
              bio: "Developer"
            }
          }
        }
      end

      let(:expected_data) do
        {
          post: {
            id: a_uuid,
            title: "Hello World Post",
            summary: "Summary 1",
            description: "Description",
            content: "This is a sample content with multiple words",
            published: nil,
            featured: nil,
            tags: [],
            author: {
              first_name: "John",
              last_name: "Doe",
              full_name: "John Doe",
              bio: "Developer",
              socials: nil
            },
            slug: "hello-world-post",
            word_count: 8,
            rating: 0,
            views: 0,
            created_at: "2025-01-15T10:30:00Z",
            updated_at: "2025-01-15T10:30:00Z"
          }
        }
      end

      it "answers with the computed fields among the others" do
        expect(perform).to have_attributes(data: match(expected_data), status: 201, version: Gem::Version.new("8"))
      end

      it "computes full_name from first_name and last_name", :aggregate_failures do
        result = perform
        expect(result.data[:post][:author][:full_name]).to eq("John Doe")
      end

      it "computes word_count from content", :aggregate_failures do
        result = perform
        expect(result.data[:post][:word_count]).to eq(8)
      end

      it "computes slug from title", :aggregate_failures do
        result = perform
        expect(result.data[:post][:slug]).to eq("hello-world-post")
      end
    end

    context "with version 9, which takes the author from an entity" do
      let(:version) { "9" }

      let(:params) do
        {
          signature: "...",
          post: {
            title: "Title 1",
            summary: "Summary 1",
            content: "Content",
            author: {
              name: "John Doe",
              bio: "Developer",
              socials: [
                {
                  provider: "twitter",
                  handle: "johndoe"
                }
              ]
            }
          }
        }
      end

      let(:expected_data) do
        {
          post: {
            id: a_uuid,
            title: "Title 1",
            summary: "Summary 1",
            content: "Content",
            tags: [],
            author: {
              name: "John Doe",
              bio: "Developer",
              socials: [{ provider: "twitter", handle: "johndoe" }]
            },
            created_at: "2025-01-15T10:30:00Z",
            updated_at: "2025-01-15T10:30:00Z"
          }
        }
      end

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 201, version: Gem::Version.new("9"))
      end

      it "returns the declared fields of what the service returned" do
        expect(perform.data).to match(expected_data)
      end

      it "answers with the status 201" do
        expect(perform.status).to eq(201)
      end

      it "runs version 9" do
        expect(perform.version).to eq(Gem::Version.new("9"))
      end

      it "returns the author as the entity describes it" do
        expect(perform.data[:post][:author]).to eq(
          name: "John Doe",
          bio: "Developer",
          socials: [{ provider: "twitter", handle: "johndoe" }]
        )
      end
    end
  end

  context "when required data for work is invalid" do
    context "with version 2, which describes the post" do
      let(:version) { "2" }

      describe "because request data is incorrect" do
        let(:params) do
          {
            post: {}
          }
        end

        it "raises Validation that names the missing attribute", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'post.title' is required but was not provided or is empty")
              )
            end
          )
        end
      end
    end

    context "with version 3, which adds the author and the tags" do
      let(:version) { "3" }

      describe "because required attribute is missing" do
        let(:params) do
          {
            signature: "...",
            post: {
              title: "Title 1",
              summary: nil,
              description: "Description 1",
              content: "...",
              tags: %w[tag1 tag2 tag3],
              author: {
                name: "John Doe",
                bio: "..."
              },
              socials: [
                {
                  provider: "twitter",
                  handle: "johndoe"
                }
              ]
            }
          }
        end

        it "raises Validation that names the missing attribute", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'post.summary' is required but was not provided or is empty")
              )
            end
          )
        end
      end

      describe "because there is invalid value in tag attribute" do
        let(:params) do
          {
            signature: "...",
            post: {
              title: "Title 1",
              summary: "Summary 1",
              description: "Description 1",
              content: "...",
              tags: ["tag1", "tag2", "tag3", 4],
              author: {
                name: "John Doe",
                bio: "...",
                socials: [
                  {
                    provider: "twitter",
                    handle: "johndoe"
                  }
                ]
              }
            }
          }
        end

        it "raises Validation that names the element and its class", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'post.tags[3]' must be a String, got Integer")
              )
            end
          )
        end
      end
    end

    context "with version 4, which casts dates and times" do
      let(:version) { "4" }

      describe "because required attribute is missing" do
        let(:params) do
          {
            signature: "...",
            post: {
              title: "Title 1",
              summary: nil,
              description: "Description 1",
              content: "...",
              tags: %w[tag1 tag2 tag3],
              author: {
                name: "John Doe",
                bio: "..."
              },
              socials: [
                {
                  provider: "twitter",
                  handle: "johndoe"
                }
              ]
            }
          }
        end

        it "raises Validation that names the missing attribute", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'post.summary' is required but was not provided or is empty")
              )
            end
          )
        end
      end

      describe "because there is invalid value in tag attribute" do
        let(:params) do
          {
            signature: "...",
            post: {
              title: "Title 1",
              summary: "Summary 1",
              description: "Description 1",
              content: "...",
              tags: ["tag1", "tag2", "tag3", 4],
              author: {
                name: "John Doe",
                bio: "...",
                socials: [
                  {
                    provider: "twitter",
                    handle: "johndoe"
                  }
                ]
              }
            }
          }
        end

        it "raises Validation that names the element and its class", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'post.tags[3]' must be a String, got Integer")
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
            expect(exception.message).to(
              eq("Version 999 not found in treaty definition")
            )
          end
        )
      end
    end

    describe "because version was not specified" do
      let(:version) { "" }

      let(:params) do
        {}
      end

      it "raises SpecifiedVersionNotFound", :aggregate_failures do
        expect { perform }.to(
          raise_error do |exception|
            expect(exception).to be_a(Treaty::Exceptions::SpecifiedVersionNotFound)
            expect(exception.message).to eq("Specified version is required for validation")
          end
        )
      end
    end
  end
end
