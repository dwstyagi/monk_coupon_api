class Coupon < ApplicationRecord
  TYPES = %w[cart_wise product_wise bxgy].freeze

  validates :coupon_type, presence: true, inclusion: { in: TYPES }
  validates :code,        presence: true, uniqueness: { case_sensitive: false }
  validates :details,     presence: true
  validates :usage_count, numericality: { greater_than_or_equal_to: 0 }
  validates :usage_limit, numericality: { greater_than: 0 }, allow_nil: true

  # Per-type schema validation — each type has different required fields
  validate :validate_details_schema

  before_validation :normalize_code          # always uppercase
  before_validation :set_default_code, on: :create  # auto-generate if blank

  scope :active,             -> { where(active: true) }
  scope :unexpired,          -> { where("expires_at IS NULL OR expires_at > ?", Time.current) }
  scope :within_usage_limit, -> { where("usage_limit IS NULL OR usage_count < usage_limit") }
  scope :available,          -> { active.unexpired }

  def cart_wise?    = coupon_type == "cart_wise"
  def product_wise? = coupon_type == "product_wise"
  def bxgy?         = coupon_type == "bxgy"

  def available?
    active? && !expired? && within_usage_limit?
  end

  def expired?
    expires_at.present? && expires_at <= Time.current
  end

  def within_usage_limit?
    usage_limit.nil? || usage_count < usage_limit
  end

  def threshold         = details["threshold"]&.to_f
  def discount_pct      = details["discount"]&.to_f
  def product_id        = details["product_id"]&.to_i
  def buy_products      = details["buy_products"] || []
  def get_products      = details["get_products"] || []
  def repetition_limit  = details["repetition_limit"]&.to_i || 1

  private

  def normalize_code
    self.code = code&.strip&.upcase
  end

  def set_default_code
    self.code ||= SecureRandom.alphanumeric(8).upcase
  end

  def validate_details_schema
    return if coupon_type.blank?

    case coupon_type
    when "cart_wise"    then validate_cart_wise_details
    when "product_wise" then validate_product_wise_details
    when "bxgy"         then validate_bxgy_details
    end
  end

  def validate_cart_wise_details
    unless details["threshold"].present? && details["threshold"].to_f > 0
      errors.add(:details, "must include a positive threshold for cart-wise coupons")
    end
    unless valid_discount_pct?(details["discount"])
      errors.add(:details, "must include a discount percentage between 1 and 100")
    end
  end

  def validate_product_wise_details
    unless details["product_id"].present? && details["product_id"].to_i > 0
      errors.add(:details, "must include a valid product_id for product-wise coupons")
    end
    unless valid_discount_pct?(details["discount"])
      errors.add(:details, "must include a discount percentage between 1 and 100")
    end
  end

  def validate_bxgy_details
    buy = details["buy_products"]
    get = details["get_products"]

    errors.add(:details, "must include a non-empty buy_products array") unless buy.is_a?(Array) && buy.any?
    errors.add(:details, "must include a non-empty get_products array") unless get.is_a?(Array) && get.any?

    Array(buy).each do |item|
      unless item["product_id"].present? && item["quantity"].to_i > 0
        errors.add(:details, "each buy_product must have product_id and quantity > 0")
      end
    end

    Array(get).each do |item|
      unless item["product_id"].present? && item["quantity"].to_i > 0
        errors.add(:details, "each get_product must have product_id and quantity > 0")
      end
    end

    rep = details["repetition_limit"]
    if rep.present? && rep.to_i < 1
      errors.add(:details, "repetition_limit must be at least 1")
    end
  end

  def valid_discount_pct?(val)
    val.present? && val.to_f > 0 && val.to_f <= 100
  end
end
