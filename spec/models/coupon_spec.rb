require "rails_helper"

RSpec.describe Coupon, type: :model do
  describe "validations" do
    context "cart_wise" do
      subject { build(:coupon, :cart_wise) }

      it { is_expected.to be_valid }

      it "requires threshold" do
        subject.details = { "discount" => 10 }
        expect(subject).not_to be_valid
      end

      it "rejects discount > 100" do
        subject.details = { "threshold" => 100, "discount" => 110 }
        expect(subject).not_to be_valid
      end
    end

    context "bxgy" do
      it "requires buy_products" do
        c = build(:coupon, :bxgy)
        c.details = c.details.except("buy_products")
        expect(c).not_to be_valid
      end
    end

    it "enforces unique code" do
      create(:coupon, :cart_wise, code: "SAVE10")
      dup = build(:coupon, :cart_wise, code: "save10")
      expect(dup).not_to be_valid
    end
  end

  describe "#available?" do
    it { expect(build(:coupon, :cart_wise)).to be_available }
    it { expect(build(:coupon, :cart_wise, :expired)).not_to be_available }
    it { expect(build(:coupon, :cart_wise, :inactive)).not_to be_available }
    it { expect(build(:coupon, :cart_wise, :usage_exhausted)).not_to be_available }
  end
end
