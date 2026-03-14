require "rails_helper"

def build_cart(items)
  Cart.new(items.map { |i| i.transform_keys(&:to_s) })
end

# ── Cart-wise ──────────────────────────────────────────────────────────────────

RSpec.describe Coupons::CartWiseApplicator do
  let(:coupon) { build(:coupon, :cart_wise, details: { "threshold" => 100, "discount" => 10 }) }

  context "above threshold" do
    let(:cart) { build_cart([ { product_id: 1, quantity: 2, price: 70.0, total_discount: 0 } ]) }
    subject { described_class.new(coupon, cart) }

    it "is applicable" do
      expect(subject.applicable?).to be true
    end

    it "calculates 10% of 140 = 14" do
      expect(subject.discount_amount).to eq(14.0)
    end

    it "updates cart total_discount" do
      expect(subject.apply.items.sum(&:total_discount)).to be_within(0.01).of(14.0)
    end
  end

  context "at threshold" do
    let(:cart) { build_cart([ { product_id: 1, quantity: 1, price: 100.0, total_discount: 0 } ]) }
    subject { described_class.new(coupon, cart) }

    it "is NOT applicable (strictly greater than)" do
      expect(subject.applicable?).to be false
    end
  end

  context "below threshold" do
    let(:cart) { build_cart([ { product_id: 1, quantity: 1, price: 50.0, total_discount: 0 } ]) }
    subject { described_class.new(coupon, cart) }

    it "is not applicable" do
      expect(subject.applicable?).to be false
    end

    it "gives zero discount" do
      expect(subject.discount_amount).to eq(0.0)
    end
  end
end

# ── Product-wise ───────────────────────────────────────────────────────────────

RSpec.describe Coupons::ProductWiseApplicator do
  let(:coupon) { build(:coupon, :product_wise, details: { "product_id" => 1, "discount" => 20 }) }

  context "product in cart" do
    let(:cart) do
      build_cart([
        { product_id: 1, quantity: 3, price: 50.0, total_discount: 0 },
        { product_id: 2, quantity: 1, price: 30.0, total_discount: 0 }
      ])
    end
    subject { described_class.new(coupon, cart) }

    it "is applicable" do
      expect(subject.applicable?).to be true
    end

    it "discounts only product 1" do
      expect(subject.discount_amount).to eq(30.0)
    end

    it "leaves product 2 untouched" do
      updated = subject.apply
      expect(updated.find_item(2).total_discount).to eq(0.0)
    end
  end

  context "product not in cart" do
    let(:cart) { build_cart([ { product_id: 99, quantity: 1, price: 100.0, total_discount: 0 } ]) }
    subject { described_class.new(coupon, cart) }

    it "is not applicable" do
      expect(subject.applicable?).to be false
    end
  end
end

# ── BxGy ───────────────────────────────────────────────────────────────────────

RSpec.describe Coupons::BxgyApplicator do
  let(:coupon) do
    build(:coupon, :bxgy, details: {
      "buy_products"     => [ { "product_id" => 1, "quantity" => 2 } ],
      "get_products"     => [ { "product_id" => 3, "quantity" => 1 } ],
      "repetition_limit" => 3
    })
  end

  subject { described_class.new(coupon, cart) }

  context "one trigger" do
    let(:cart) do
      build_cart([
        { product_id: 1, quantity: 2, price: 50.0, total_discount: 0 },
        { product_id: 3, quantity: 1, price: 25.0, total_discount: 0 }
      ])
    end

    it "is applicable" do
      expect(subject.applicable?).to be true
    end

    it "gives 1 free unit of product 3" do
      expect(subject.discount_amount).to eq(25.0)
    end
  end

  context "not enough buy products" do
    let(:cart) do
      build_cart([
        { product_id: 1, quantity: 1, price: 50.0, total_discount: 0 },
        { product_id: 3, quantity: 1, price: 25.0, total_discount: 0 }
      ])
    end

    it "is not applicable" do
      expect(subject.applicable?).to be false
    end
  end

  context "get product not in cart" do
    let(:cart) { build_cart([ { product_id: 1, quantity: 2, price: 50.0, total_discount: 0 } ]) }

    it "gives zero discount" do
      expect(subject.discount_amount).to eq(0.0)
    end
  end

  context "repetition limit capping" do
    let(:cart) do
      build_cart([
        { product_id: 1, quantity: 8, price: 50.0, total_discount: 0 },
        { product_id: 3, quantity: 5, price: 25.0, total_discount: 0 }
      ])
    end

    # 8 / 2 = 4 raw triggers, but limit is 3 → 3 triggers → 3 * 25 = 75
    it "caps at repetition_limit" do
      expect(subject.discount_amount).to eq(75.0)
    end
  end

  context "fewer get items than earned" do
    let(:cart) do
      build_cart([
        { product_id: 1, quantity: 6, price: 50.0, total_discount: 0 },
        { product_id: 3, quantity: 2, price: 25.0, total_discount: 0 }  # only 2, earned 3
      ])
    end

    it "only gifts what is in cart" do
      expect(subject.discount_amount).to eq(50.0)
    end
  end
end
