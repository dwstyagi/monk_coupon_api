puts "Seeding coupons..."

Coupon.destroy_all

Coupon.create!(
  coupon_type: "cart_wise",
  code:        "CART10",
  details:     { "threshold" => 100, "discount" => 10 },
  active:      true
)

Coupon.create!(
  coupon_type: "cart_wise",
  code:        "BIGSPEND20",
  details:     { "threshold" => 500, "discount" => 20 },
  active:      true,
  usage_limit: 100
)

Coupon.create!(
  coupon_type: "cart_wise",
  code:        "EXPIREDCART",
  details:     { "threshold" => 50, "discount" => 5 },
  active:      true,
  expires_at:  1.day.ago
)

Coupon.create!(
  coupon_type: "product_wise",
  code:        "PROD1OFF20",
  details:     { "product_id" => 1, "discount" => 20 },
  active:      true
)

Coupon.create!(
  coupon_type: "product_wise",
  code:        "PROD2OFF15",
  details:     { "product_id" => 2, "discount" => 15 },
  active:      true
)

Coupon.create!(
  coupon_type: "bxgy",
  code:        "B3G1",
  details: {
    "buy_products"     => [
      { "product_id" => 1, "quantity" => 3 },
      { "product_id" => 2, "quantity" => 3 }
    ],
    "get_products"     => [ { "product_id" => 3, "quantity" => 1 } ],
    "repetition_limit" => 2
  },
  active: true
)

Coupon.create!(
  coupon_type: "bxgy",
  code:        "B2G2",
  details: {
    "buy_products"     => [ { "product_id" => 4, "quantity" => 2 } ],
    "get_products"     => [
      { "product_id" => 5, "quantity" => 1 },
      { "product_id" => 6, "quantity" => 1 }
    ],
    "repetition_limit" => 3
  },
  active: true
)

puts "Done. Created #{Coupon.count} coupons."
