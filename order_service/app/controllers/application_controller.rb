class ApplicationController < ActionController::API
  before_action :set_trace_id
  after_action :reset_current

  rescue_from ActionController::ParameterMissing, with: :render_unprocessable_entity
  rescue_from ActiveRecord::RecordInvalid, with: :render_unprocessable_entity
  rescue_from ArgumentError, with: :render_unprocessable_entity
  rescue_from Application::Errors::InvalidRequest, with: :render_unprocessable_entity

  rescue_from Application::Errors::CustomerNotFound, with: :render_customer_not_found
  rescue_from Application::Errors::DependencyUnavailable, with: :render_service_unavailable

  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

  private

  def set_trace_id
    Current.trace_id = request.request_id
  end

  def reset_current
    Current.reset
  end

  def render_unprocessable_entity(error)
    StructuredLogger.warn(
      message: "request_invalid",
      error: error.class.name,
      error_message: error.message
    )
    render json: { error: { code: "unprocessable_entity", message: error.message } }, status: 422
  end

  def render_customer_not_found(error)
    StructuredLogger.warn(message: "customer_not_found", error_message: error.message)
    render json: { error: { code: "customer_not_found", message: error.message } }, status: 422
  end

  def render_service_unavailable(error)
    StructuredLogger.error(message: "dependency_unavailable", error_message: error.message)
    render json: { error: { code: "service_unavailable", message: "Upstream dependency unavailable" } },
           status: :service_unavailable
  end

  def render_not_found(_error)
    render json: { error: { code: "not_found", message: "Not found" } }, status: :not_found
  end
end
