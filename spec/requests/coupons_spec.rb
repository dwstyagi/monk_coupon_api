require "rails_helper"

RSpec.describe "Api::V1::Coupons", type: :request do
  let(:headers) { { "Content-Type" => "application/json" } }

  describe "GET /api/v1/coupons" do
    before { create_list(:coupon, 3, :cart_wise) }

    it "returns paginated coupons" do
      get "/api/v1/coupons", headers: headers
      expect(response).to have_http_status(:ok)
      json = JSON.parse(response.body)
      expect(json["coupons"].size).to eq(3)
      expect(json["meta"]["total_count"]).to eq(3)
    end

    it "filters by type" do
      create(:coupon, :bxgy)
      get "/api/v1/coupons?type=bxgy", headers: headers
      json = JSON.parse(response.body)
      expect(json["coupons"].all? { |c| c["coupon_type"] == "bxgy" }).to be true
    end
  end

  describe "POST /api/v1/coupons" do
    it "creates a cart_wise coupon" do
      payload = {
        coupon: { coupon_type: "cart_wise", details: { threshold: 100, discount: 10 } }
      }
      post "/api/v1/coupons", params: payload.to_json, headers: headers
      expect(response).to have_http_status(:created)
    end

    it "returns 422 for invalid details" do
      payload = { coupon: { coupon_type: "cart_wise", details: { discount: 10 } } }
      post "/api/v1/coupons", params: payload.to_json, headers: headers
      expect(response).to have_http_status(:unprocessable_entity)
    end
  end

  describe "POST /api/v1/applicable-coupons" do
    let!(:c1) { create(:coupon, :cart_wise, details: { "threshold" => 100, "discount" => 10 }) }
    let!(:c2) { create(:coupon, :cart_wise, :expired) }

    let(:payload) do
      { cart: { items: [ { product_id: 1, quantity: 2, price: 60.0 } ] } }.to_json
    end

    it "returns applicable coupons excluding expired ones" do
      post "/api/v1/applicable-coupons", params: payload, headers: headers
      ids = JSON.parse(response.body)["applicable_coupons"].map { |c| c["coupon_id"] }
      expect(ids).to include(c1.id)
      expect(ids).not_to include(c2.id)
    end

    it "returns 400 for empty cart" do
      post "/api/v1/applicable-coupons",
        params: { cart: { items: [] } }.to_json,
        headers: headers
      expect(response).to have_http_status(:bad_request)
    end
  end

  describe "POST /api/v1/apply-coupon/:id" do
    let(:cart_payload) do
      { cart: { items: [ { product_id: 1, quantity: 2, price: 60.0 } ] } }.to_json
    end

    context "valid cart_wise coupon" do
      let!(:coupon) { create(:coupon, :cart_wise, details: { "threshold" => 100, "discount" => 10 }) }

      it "returns updated cart with discount" do
        post "/api/v1/apply-coupon/#{coupon.id}", params: cart_payload, headers: headers
        body = JSON.parse(response.body)
        expect(body["updated_cart"]["total_discount"]).to eq(12.0)
        expect(body["updated_cart"]["final_price"]).to eq(108.0)
      end

      it "increments usage_count" do
        expect {
          post "/api/v1/apply-coupon/#{coupon.id}", params: cart_payload, headers: headers
        }.to change { coupon.reload.usage_count }.by(1)
      end
    end

    context "expired coupon" do
      let!(:coupon) { create(:coupon, :cart_wise, :expired) }

      it "returns 422 with descriptive error" do
        post "/api/v1/apply-coupon/#{coupon.id}", params: cart_payload, headers: headers
        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)["error"]).to match(/expired/i)
      end
    end

    it "returns 404 for unknown id" do
      post "/api/v1/apply-coupon/99999", params: cart_payload, headers: headers
      expect(response).to have_http_status(:not_found)
    end
  end
end
