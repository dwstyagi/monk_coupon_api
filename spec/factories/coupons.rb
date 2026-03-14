FactoryBot.define do
  factory :coupon do
    sequence(:code) { |n| "COUPON#{n}" }
    active      { true }
    expires_at  { nil }
    usage_limit { nil }

    trait :cart_wise do
      coupon_type { "cart_wise" }
      details { { "threshold" => 100, "discount" => 10 } }
    end

    trait :product_wise do
      coupon_type { "product_wise" }
      details { { "product_id" => 1, "discount" => 20 } }
    end

    trait :bxgy do
      coupon_type { "bxgy" }
      details do
        {
          "buy_products"     => [ { "product_id" => 1, "quantity" => 3 } ],
          "get_products"     => [ { "product_id" => 3, "quantity" => 1 } ],
          "repetition_limit" => 2
        }
      end
    end

    trait :expired do
      expires_at { 1.day.ago }
    end

    trait :inactive do
      active { false }
    end
    trait :usage_exhausted do
      usage_limit { 1 }
      usage_count { 1 }
    end
  end
end
