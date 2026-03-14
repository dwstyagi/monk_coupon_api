module Coupons
  # Applies a percentage discount to the entire cart
  # when cart_total strictly exceeds the threshold.
  class CartWiseApplicator < BaseApplicator
    def applicable?
      cart.cart_total > coupon.threshold
    end

    def discount_amount
      return 0.0 unless applicable?
      (cart.cart_total * coupon.discount_pct / 100.0).round(2)
    end

    # Distributes the cart-level discount proportionally across items
    # so each item has a meaningful total_discount for receipt display.
    def apply
      return cart unless applicable?

      total_disc = discount_amount
      total      = cart.cart_total

      updated = cart.items.map do |item|
        proportion = total > 0 ? item.line_total / total : 0.0
        item_disc  = (total_disc * proportion).round(2)
        item_to_h(item, total_discount: item.total_discount + item_disc)
      end

      Cart.new(updated)
    end

    private

    def item_to_h(item, total_discount: item.total_discount)
      {
        "product_id"     => item.product_id,
        "quantity"       => item.quantity,
        "price"          => item.price,
        "total_discount" => total_discount
      }
    end
  end
end
