module Coupons
  # Applies a percentage discount to all units of a specific product.
  class ProductWiseApplicator < BaseApplicator
    def applicable?
      target_item.present?
    end

    def discount_amount
      return 0.0 unless applicable?
      (target_item.line_total * coupon.discount_pct / 100.0).round(2)
    end

    def apply
      return cart unless applicable?

      updated = cart.items.map do |item|
        if item.product_id == coupon.product_id
          disc = (item.line_total * coupon.discount_pct / 100.0).round(2)
          item_to_h(item, total_discount: item.total_discount + disc)
        else
          item_to_h(item)
        end
      end

      Cart.new(updated)
    end

    private

    def target_item
      @target_item ||= cart.find_item(coupon.product_id)
    end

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
