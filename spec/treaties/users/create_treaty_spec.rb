# frozen_string_literal: true

RSpec.describe Users::CreateTreaty do
  subject(:perform) { described_class.call!(inventory:, version:, params:) }

  include_context "with frozen time"

  let(:inventory) { Treaty::Action::Inventory::Collection.new }

  it_behaves_like "check treaty class info",
                  versions: [
                    {
                      version: "1",
                      segments: [1],
                      default: false,
                      summary: "User creation with format validation examples",
                      deprecated: false,
                      executor: {
                        executor: "Users::CreateService",
                        method: :call
                      },
                      request: {
                        attributes: {
                          user: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              email: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil },
                                  format: { is: :email, message: nil }
                                },
                                attributes: {}
                              },
                              username: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              },
                              password: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil },
                                  format: {
                                    is: :password,
                                    message: "Password must be 8-16 characters with at least one digit, " \
                                             "lowercase, and uppercase letter"
                                  }
                                },
                                attributes: {}
                              },
                              recovery_email: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :email, message: "Recovery email must be valid" }
                                },
                                attributes: {}
                              },
                              birth_date: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :date, message: nil }
                                },
                                attributes: {}
                              },
                              preferred_notification_time: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :time, message: nil }
                                },
                                attributes: {}
                              },
                              email_verified: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :boolean, message: nil }
                                },
                                attributes: {}
                              },
                              external_id: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :uuid, message: nil }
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
                          user: {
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
                              email: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :email, message: nil }
                                },
                                attributes: {}
                              },
                              username: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil }
                                },
                                attributes: {}
                              },
                              recovery_email: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :email, message: nil }
                                },
                                attributes: {}
                              },
                              birth_date: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :date, message: nil }
                                },
                                attributes: {}
                              },
                              preferred_notification_time: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :time, message: nil }
                                },
                                attributes: {}
                              },
                              email_verified: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :boolean, message: nil }
                                },
                                attributes: {}
                              },
                              external_id: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :uuid, message: nil }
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
                      version: "2",
                      segments: [2],
                      default: false,
                      summary: "Extended user creation with Entity-based definition",
                      deprecated: false,
                      executor: {
                        executor: "Users::CreateService",
                        method: :call
                      },
                      request: {
                        attributes: {
                          user: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              email: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil },
                                  format: { is: :email, message: nil }
                                },
                                attributes: {}
                              },
                              username: {
                                type: :string,
                                options: {
                                  required: { is: true, message: "Username is required" }
                                },
                                attributes: {}
                              },
                              recovery_email: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :email, message: "Recovery email must be a valid email address" }
                                },
                                attributes: {}
                              },
                              password: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil },
                                  format: { is: :password, message: Proc }
                                },
                                attributes: {}
                              },
                              role: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  inclusion: { in: %w[admin user guest], message: nil },
                                  default: { is: "user", message: nil }
                                },
                                attributes: {}
                              },
                              last_login_at: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :datetime, message: nil }
                                },
                                attributes: {}
                              },
                              birth_date: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :date, message: nil }
                                },
                                attributes: {}
                              },
                              preferred_notification_time: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :time, message: nil }
                                },
                                attributes: {}
                              },
                              email_verified: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :boolean, message: nil }
                                },
                                attributes: {}
                              },
                              session_duration: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :duration, message: nil }
                                },
                                attributes: {}
                              },
                              external_id: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :uuid, message: nil }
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
                          user: {
                            type: :object,
                            options: {
                              required: { is: true, message: nil }
                            },
                            attributes: {
                              id: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil }
                                },
                                attributes: {}
                              },
                              email: {
                                type: :string,
                                options: {
                                  required: { is: true, message: nil },
                                  format: { is: :email, message: nil }
                                },
                                attributes: {}
                              },
                              username: {
                                type: :string,
                                options: {
                                  required: { is: true, message: "Username is required" }
                                },
                                attributes: {}
                              },
                              recovery_email: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :email, message: "Recovery email must be a valid email address" }
                                },
                                attributes: {}
                              },
                              role: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  inclusion: { in: %w[admin user guest], message: nil },
                                  default: { is: "user", message: nil }
                                },
                                attributes: {}
                              },
                              last_login_at: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :datetime, message: nil }
                                },
                                attributes: {}
                              },
                              birth_date: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :date, message: nil }
                                },
                                attributes: {}
                              },
                              preferred_notification_time: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :time, message: nil }
                                },
                                attributes: {}
                              },
                              email_verified: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :boolean, message: nil },
                                  default: { is: "false", message: nil }
                                },
                                attributes: {}
                              },
                              session_duration: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :duration, message: nil }
                                },
                                attributes: {}
                              },
                              external_id: {
                                type: :string,
                                options: {
                                  required: { is: false, message: nil },
                                  format: { is: :uuid, message: nil }
                                },
                                attributes: {}
                              },
                              created_at: {
                                type: :time,
                                options: {
                                  required: { is: true, message: nil },
                                  cast: { to: :string, message: nil }
                                },
                                attributes: {}
                              },
                              updated_at: {
                                type: :time,
                                options: {
                                  required: { is: true, message: nil },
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
    context "with version 1, which describes the user in blocks" do
      let(:version) { "1" }

      let(:params) do
        {
          user: {
            email: "user@example.com",
            username: "johndoe",
            password: "SecurePass123",
            recovery_email: "recovery@example.com",
            birth_date: "1990-01-15",
            preferred_notification_time: "10:30:00",
            email_verified: "true",
            external_id: "550e8400-e29b-41d4-a716-446655440000"
          }
        }
      end

      let(:expected_data) do
        {
          user: {
            id: a_uuid,
            email: "user@example.com",
            username: "johndoe",
            recovery_email: "recovery@example.com",
            birth_date: "1990-01-15",
            preferred_notification_time: "10:30:00",
            email_verified: "true",
            external_id: "550e8400-e29b-41d4-a716-446655440000",
            created_at: Time.utc(2025, 1, 15, 10, 30),
            updated_at: Time.utc(2025, 1, 15, 10, 30)
          }
        }
      end

      it "accepts the request" do
        expect(perform).to have_attributes(data: match(expected_data), status: 201, version: Gem::Version.new("1"))
      end

      it "returns the declared fields of what the service returned" do
        expect(perform.data).to match(expected_data)
      end

      it "answers with the status 201" do
        expect(perform.status).to eq(201)
      end

      it "runs version 1" do
        expect(perform.version).to eq(Gem::Version.new("1"))
      end
    end

    context "with version 2, which is made of entities" do
      let(:version) { "2" }

      let(:params) do
        {
          user: {
            email: "user@example.com",
            username: "johndoe",
            password: "SecurePass123",
            role: "admin",
            recovery_email: "recovery@example.com",
            last_login_at: "2025-01-14T08:00:00Z",
            birth_date: "1990-01-15",
            preferred_notification_time: "10:30:00",
            email_verified: "false",
            session_duration: "PT2H",
            external_id: "550e8400-e29b-41d4-a716-446655440000"
          }
        }
      end

      let(:expected_data) do
        {
          user: {
            id: a_uuid,
            email: "user@example.com",
            username: "johndoe",
            recovery_email: "recovery@example.com",
            role: "admin",
            last_login_at: "2025-01-14T08:00:00Z",
            birth_date: "1990-01-15",
            preferred_notification_time: "10:30:00",
            email_verified: "false",
            session_duration: "PT2H",
            external_id: "550e8400-e29b-41d4-a716-446655440000",
            created_at: "2025-01-15T10:30:00Z",
            updated_at: "2025-01-15T10:30:00Z"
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
    end
  end

  context "when required data for work is invalid" do
    context "with version 1, which describes the user in blocks" do
      let(:version) { "1" }

      describe "because email has invalid format" do
        let(:params) do
          {
            user: {
              email: "invalid-email",
              username: "johndoe",
              password: "SecurePass123"
            }
          }
        end

        it "raises Validation that names the attribute and the format", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'user.email' has invalid email format")
              )
            end
          )
        end
      end

      describe "because password has invalid format" do
        let(:params) do
          {
            user: {
              email: "user@example.com",
              username: "johndoe",
              password: "weak"
            }
          }
        end

        it "raises Validation with the message of the contract", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Password must be 8-16 characters with at least one digit, lowercase, and uppercase letter")
              )
            end
          )
        end
      end

      describe "because birth_date has invalid format" do
        let(:params) do
          {
            user: {
              email: "user@example.com",
              username: "johndoe",
              password: "SecurePass123",
              birth_date: "not-a-date"
            }
          }
        end

        it "raises Validation that names the attribute and the format", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'user.birth_date' has invalid date format")
              )
            end
          )
        end
      end

      describe "because email_verified has invalid format" do
        let(:params) do
          {
            user: {
              email: "user@example.com",
              username: "johndoe",
              password: "SecurePass123",
              email_verified: "yes"
            }
          }
        end

        it "raises Validation that names the attribute and the format", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'user.email_verified' has invalid boolean format")
              )
            end
          )
        end
      end

      describe "because external_id has invalid UUID format" do
        let(:params) do
          {
            user: {
              email: "user@example.com",
              username: "johndoe",
              password: "SecurePass123",
              external_id: "not-a-uuid"
            }
          }
        end

        it "raises Validation that names the attribute and the format", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'user.external_id' has invalid uuid format")
              )
            end
          )
        end
      end
    end

    context "with version 2, which is made of entities" do
      let(:version) { "2" }

      {
        email: "invalid-email",
        role: "superadmin",
        last_login_at: "not-a-datetime",
        birth_date: "not-a-date",
        email_verified: "yes",
        external_id: "not-a-uuid"
      }.each do |attribute, value|
        describe "because #{attribute} is #{value}" do
          let(:params) do
            { user: { email: "user@example.com", username: "johndoe", password: "SecurePass123", attribute => value } }
          end

          it "raises Validation that names the attribute" do
            expect { perform }.to raise_error(Treaty::Exceptions::Validation, /\b#{attribute}'/)
          end
        end
      end

      {
        username: ["", "Username is required"],
        password: ["weak", "Password must be 8-16 characters with at least one digit, lowercase, and uppercase letter"],
        recovery_email: ["not-an-email", "Recovery email must be a valid email address"]
      }.each do |attribute, (value, message)|
        describe "because #{attribute} is #{value.inspect} and has a message of its own" do
          let(:params) do
            { user: { email: "user@example.com", username: "johndoe", password: "SecurePass123", attribute => value } }
          end

          it "raises Validation with that message" do
            expect { perform }.to raise_error(Treaty::Exceptions::Validation, message)
          end
        end
      end

      describe "because session_duration has invalid format" do
        let(:params) do
          {
            user: {
              email: "user@example.com",
              username: "johndoe",
              password: "SecurePass123",
              role: "user",
              session_duration: "invalid duration"
            }
          }
        end

        it "raises Validation that names the attribute and the format", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'user.session_duration' has invalid duration format")
              )
            end
          )
        end
      end

      describe "because preferred_notification_time has invalid format" do
        let(:params) do
          {
            user: {
              email: "user@example.com",
              username: "johndoe",
              password: "SecurePass123",
              role: "user",
              preferred_notification_time: "not-a-time"
            }
          }
        end

        it "raises Validation that names the attribute and the format", :aggregate_failures do
          expect { perform }.to(
            raise_error do |exception|
              expect(exception).to be_a(Treaty::Exceptions::Validation)
              expect(exception.message).to(
                eq("Attribute 'user.preferred_notification_time' has invalid time format")
              )
            end
          )
        end
      end
    end
  end
end
