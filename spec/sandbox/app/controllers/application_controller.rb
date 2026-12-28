# frozen_string_literal: true

class ApplicationController < ActionController::API
  rescue_from Treaty::Exceptions::Rejection, with: :render_treaty_rejection_error

  private

  def render_treaty_rejection_error(exception)
    render json: build_error_response_for(exception),
           status: exception.status
  end

  def build_error_response_for(exception)
    {
      error: {
        message: exception.message
      }
    }
  end
end
