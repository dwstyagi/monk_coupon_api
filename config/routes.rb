Rails.application.routes.draw do
  namespace :api do
    namespace :v1 do
      resources :coupons, only: [ :index, :show, :create, :update, :destroy ]

      post "applicable-coupons", to: "coupons#applicable"
      post "apply-coupon/:id",   to: "coupons#apply", as: :apply_coupon
    end
  end

  get "/health", to: proc { [ 200, {}, [ { status: "ok" }.to_json ] ] }
end
