module Coupons
  class ApplicableCouponsService
    Result = Data.define(:coupon_id, :type, :code, :discount)

    def initialize(cart)
      @cart = cart
    end

    def call
      Coupon.available.within_usage_limit.filter_map do |coupon|
        applicator = BaseApplicator.for(coupon, @cart)
        next unless applicator.applicable?

        Result.new(
          coupon_id: coupon.id,
          type:      coupon.coupon_type,
          code:      coupon.code,
          discount:  applicator.discount_amount
        )
      end
    end
  end
end
