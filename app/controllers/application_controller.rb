class ApplicationController < ActionController::API
  # Global rescue handlers
  rescue_from ActiveRecord::RecordNotFound,      with: :not_found
  rescue_from ActionController::ParameterMissing, with: :bad_request
  rescue_from ArgumentError,                      with: :bad_request

  private

  def not_found(err = nil)
    render json: { error: err&.message || "Resource not found" }, status: :not_found
  end

  def bad_request(err = nil)
    render json: { error: err&.message || "Bad request" }, status: :bad_request
  end

  def unprocessable(errors)
    render json: { errors: Array(errors) }, status: :unprocessable_entity
  end

  # Parses and validates the cart from the request body.
  # Raises ArgumentError (caught above) if invalid.
  def parse_cart!
    raw  = params.require(:cart).permit!.to_h
    cart = Cart.new(raw["items"] || [])
    unless cart.valid?
      raise ArgumentError,
        "Cart must contain at least one item with product_id, quantity > 0, and price >= 0"
    end
    cart
  end
end
