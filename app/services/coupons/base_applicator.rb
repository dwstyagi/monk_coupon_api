module Coupons
  class BaseApplicator
    attr_reader :coupon, :cart

    def initialize(coupon, cart)
      @coupon = coupon
      @cart   = cart
    end

    # Must return true/false
    def applicable?
      raise NotImplementedError, "#{self.class}#applicable? not implemented"
    end

    # Must return a Float — the total discount this coupon gives
    def discount_amount
      raise NotImplementedError, "#{self.class}#discount_amount not implemented"
    end

    # Must return a new Cart with discounts reflected in item.total_discount
    def apply
      raise NotImplementedError, "#{self.class}#apply not implemented"
    end

    # Factory method — returns the right applicator for a coupon's type.
    # Adding a new coupon type means adding ONE new when-branch here
    # and creating the corresponding class. Zero other files change.
    def self.for(coupon, cart)
      klass = case coupon.coupon_type
      when "cart_wise"    then Coupons::CartWiseApplicator
      when "product_wise" then Coupons::ProductWiseApplicator
      when "bxgy"         then Coupons::BxgyApplicator
      else raise ArgumentError, "Unknown coupon type: #{coupon.coupon_type}"
      end
      klass.new(coupon, cart)
    end
  end
end
