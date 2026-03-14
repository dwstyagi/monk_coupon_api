module Api
  module V1
    class CouponsController < BaseController
      # GET /api/v1/coupons
      # Query params: ?type=, ?active=, ?page=, ?per_page=
      def index
        scope = Coupon.all
        scope = scope.where(coupon_type: params[:type]) if params[:type].present?
        scope = scope.where(active: to_bool(params[:active])) if params.key?(:active)
        scope = scope.order(created_at: :desc)

        page     = [ params.fetch(:page, 1).to_i, 1 ].max
        per_page = [ [ params.fetch(:per_page, 20).to_i, 1 ].max, 100 ].min

        coupons = scope.page(page).per(per_page)

        render json: {
          coupons: coupons.map { |c| serialize(c) },
          meta: {
            total_count:  scope.count,
            current_page: page,
            per_page:     per_page
          }
        }
      end

      # GET /api/v1/coupons/:id
      def show
        render json: { coupon: serialize(coupon) }
      end

      # POST /api/v1/coupons
      def create
        c = Coupon.new(coupon_params)
        if c.save
          render json: { coupon: serialize(c) }, status: :created
        else
          unprocessable(c.errors.full_messages)
        end
      end

      # PUT /api/v1/coupons/:id
      def update
        if coupon.update(coupon_params)
          render json: { coupon: serialize(coupon) }
        else
          unprocessable(coupon.errors.full_messages)
        end
      end

      # DELETE /api/v1/coupons/:id
      def destroy
        coupon.destroy!
        render json: { message: "Coupon deleted successfully" }
      end

      # POST /api/v1/applicable-coupons
      def applicable
        cart    = parse_cart!
        results = Coupons::ApplicableCouponsService.new(cart).call

        render json: {
          applicable_coupons: results.map { |r|
            { coupon_id: r.coupon_id, type: r.type, code: r.code, discount: r.discount }
          }
        }
      end

      # POST /api/v1/apply-coupon/:id
      def apply
        cart    = parse_cart!
        service = Coupons::ApplyCouponService.new(coupon, cart)
        updated = service.call

        if service.success?
          render json: { updated_cart: updated.to_response }
        else
          render json: { error: service.error }, status: :unprocessable_entity
        end
      end

      private

      def coupon
        @coupon ||= Coupon.find(params[:id])
      end

      def coupon_params
        coupon = params.require(:coupon)
        raw_details = coupon[:details]

        # Exclude :details before permit to avoid "Unpermitted parameter" warning.
        # details is JSONB with arbitrary keys per type, so we extract it separately.
        permitted = coupon.except(:details).permit(
          :coupon_type, :code, :active, :expires_at, :usage_limit
        ).to_h

        permitted["details"] = raw_details.to_unsafe_h if raw_details.present?
        permitted
      end

      def serialize(c)
        {
          id:           c.id,
          coupon_type:  c.coupon_type,
          code:         c.code,
          details:      c.details,
          active:       c.active,
          expires_at:   c.expires_at,
          usage_limit:  c.usage_limit,
          usage_count:  c.usage_count,
          available:    c.available?,
          created_at:   c.created_at,
          updated_at:   c.updated_at
        }
      end

      def to_bool(val)
        ActiveModel::Type::Boolean.new.cast(val)
      end
    end
  end
end
