class CreateCoupons < ActiveRecord::Migration[8.1]
  def change
    create_table :coupons do |t|
      # Core fields
      t.string   :coupon_type,  null: false          # 'cart_wise', 'product_wise', 'bxgy'
      t.string   :code,         null: false           # Unique coupon code e.g. "SAVE10"
      t.jsonb    :details,      null: false, default: {}

      # Availability controls (Bonus)
      t.boolean  :active,       null: false, default: true
      t.datetime :expires_at                          # nil = never expires
      t.integer  :usage_limit                         # nil = unlimited
      t.integer  :usage_count,  null: false, default: 0

      t.timestamps
    end

    add_index :coupons, :code,        unique: true
    add_index :coupons, :coupon_type
    add_index :coupons, :active
    add_index :coupons, :expires_at
  end
end
