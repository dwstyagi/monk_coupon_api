# Encapsulates the cart JSON payload.
# Normalises items and provides query helpers used by all applicators.
class Cart
  attr_reader :items

  # Immutable item struct
  Item = Data.define(:product_id, :quantity, :price, :total_discount) do
    def line_total        = quantity * price
    def discounted_total  = line_total - total_discount
  end

  def initialize(raw_items)
    @items = Array(raw_items).map { |i| build_item(i) }
  end

  # Sum of all line totals before any discounts
  def cart_total
    @cart_total ||= items.sum(&:line_total)
  end

  # Sum of all line totals after per-item discounts
  def final_total
    items.sum(&:discounted_total)
  end

  def find_item(product_id)
    items.find { |i| i.product_id == product_id.to_i }
  end

  def product_ids
    items.map(&:product_id)
  end

  def valid?
    items.any? && items.all? { |i| i.quantity > 0 && i.price >= 0 }
  end

  # Serialise to the response shape expected by the spec
  def to_response(total_discount: nil)
    disc = total_discount || items.sum(&:total_discount)
    {
      items: items.map { |i|
        {
          product_id:     i.product_id,
          quantity:       i.quantity,
          price:          i.price.round(2),
          total_discount: i.total_discount.round(2)
        }
      },
      total_price:    cart_total.round(2),
      total_discount: disc.round(2),
      final_price:    (cart_total - disc).round(2)
    }
  end

  private

  def build_item(raw)
    Item.new(
      product_id:     raw["product_id"].to_i,
      quantity:       raw["quantity"].to_i,
      price:          raw["price"].to_f,
      total_discount: raw["total_discount"].to_f   # 0.0 on fresh carts
    )
  end
end
