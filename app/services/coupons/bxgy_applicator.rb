module Coupons
  # Buy X products from the "buy pool", get Y products from the "get pool" free.
  #
  # Algorithm assumptions
  #
  # The buy_products array defines a POOL. Any unit of any buy-product
  # contributes toward the required buy quantity. This is OR/pool logic,
  # not AND logic (see Assumption #3 in the README).
  #
  # Step 1: For each buy rule, count how many qualifying units are in the cart
  #         (capped per-product at quantity * repetition_limit so one product
  #         can't single-handedly trigger more than the limit allows).
  # Step 2: Sum all qualifying units → divide by total required buy qty
  #         → triggers = min(result, repetition_limit)
  # Step 3: Distribute free units across get_products in order (capped by
  #         what's actually in the cart — we cannot give more free than owned).
  #
  class BxgyApplicator < BaseApplicator
    def applicable?
      times_triggered > 0
    end

    def discount_amount
      return 0.0 unless applicable?
      free_items_map.sum { |pid, qty| unit_price(pid) * qty }.round(2)
    end

    def apply
      return cart unless applicable?

      free_map = free_items_map
      updated  = cart.items.map do |item|
        free_qty = free_map[item.product_id] || 0
        if free_qty > 0
          disc = (unit_price(item.product_id) * free_qty).round(2)
          item_to_h(item, total_discount: item.total_discount + disc)
        else
          item_to_h(item)
        end
      end

      Cart.new(updated)
    end

    private

    # How many full deal cycles trigger, capped at repetition_limit.
    def times_triggered
      @times_triggered ||= begin
        total_required = coupon.buy_products.sum { |bp| bp["quantity"].to_i }
        return 0 if total_required == 0

        # Sum qualifying buy units across all buy products
        qualifying_units = coupon.buy_products.sum do |bp|
          cart_item = cart.find_item(bp["product_id"])
          next 0 unless cart_item

          # Don't let a single product contribute more than its share of the limit
          max_contribution = bp["quantity"].to_i * coupon.repetition_limit
          [ cart_item.quantity, max_contribution ].min
        end

        raw = qualifying_units / total_required
        [ raw, coupon.repetition_limit ].min
      end
    end

    # Returns { product_id => free_quantity } for all eligible get-products.
    # A get-product is only gifted if it is already in the cart.
    def free_items_map
      @free_items_map ||= begin
        result = {}
        coupon.get_products.each do |gp|
          pid       = gp["product_id"].to_i
          per_cycle = gp["quantity"].to_i
          cart_item = cart.find_item(pid)

          next unless cart_item   # must be in cart to receive as free

          max_free    = per_cycle * times_triggered
          actual_free = [ max_free, cart_item.quantity ].min
          result[pid] = actual_free if actual_free > 0
        end
        result
      end
    end

    def unit_price(product_id)
      cart.find_item(product_id)&.price.to_f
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
