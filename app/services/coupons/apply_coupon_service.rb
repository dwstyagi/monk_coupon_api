module Coupons
  class ApplyCouponService
    attr_reader :error

    def initialize(coupon, cart)
      @coupon = coupon
      @cart   = cart
      @error  = nil
    end

    def call
      unless @coupon.available?
        @error = unavailability_reason
        return nil
      end

      applicator = BaseApplicator.for(@coupon, @cart)

      unless applicator.applicable?
        @error = "Coupon conditions are not met for the given cart"
        return nil
      end

      updated_cart = applicator.apply
      # Increment usage atomically to reduce (but not eliminate) race conditions
      @coupon.increment!(:usage_count)
      updated_cart
    end

    def success? = @error.nil?

    private

    def unavailability_reason
      return "Coupon is inactive"          unless @coupon.active?
      return "Coupon has expired"          if @coupon.expired?
      return "Coupon usage limit reached"  unless @coupon.within_usage_limit?
      "Coupon is not available"
    end
  end
end
