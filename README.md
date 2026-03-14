# Monk Commerce — Coupons Management API

A RESTful API built with **Ruby on Rails 8.1 (API mode)** and **PostgreSQL** to manage and apply discount coupons for an e-commerce platform.

---

## Table of Contents

1. [Tech Stack](#tech-stack)
2. [Getting Started](#getting-started)
3. [API Reference](#api-reference)
4. [Coupon Types & Examples](#coupon-types--examples)
5. [Implemented Cases](#implemented-cases)
6. [Unimplemented Cases (Considered)](#unimplemented-cases-considered)
7. [Assumptions](#assumptions)
8. [Limitations](#limitations)
9. [Architecture Decisions](#architecture-decisions)

---

## Tech Stack

| Layer      | Technology                      |
|------------|---------------------------------|
| Framework  | Ruby on Rails 8.1 (API mode)    |
| Database   | PostgreSQL (JSONB for details)  |
| Testing    | RSpec, FactoryBot, Shoulda      |
| Pagination | Kaminari                        |
| CORS       | rack-cors                       |

---

## Getting Started

```bash
# 1. Clone and install
git clone https://github.com/dwstyagi/monk_coupon_api.git
cd monk_coupon_api
bundle install

# 2. Setup database
rails db:create db:migrate db:seed

# 3. Run server
rails s -p 3000

# 4. Run tests
bundle exec rspec --format documentation
```

---

## API Reference

All endpoints are prefixed with `/api/v1`.

### Endpoints

| Method | Path                        | Description                        |
|--------|-----------------------------|------------------------------------|
| GET    | `/coupons`                  | List all coupons (paginated)       |
| GET    | `/coupons/:id`              | Get a specific coupon              |
| POST   | `/coupons`                  | Create a new coupon                |
| PUT    | `/coupons/:id`              | Update a coupon                    |
| DELETE | `/coupons/:id`              | Delete a coupon                    |
| POST   | `/applicable-coupons`       | Get all coupons applicable to cart |
| POST   | `/apply-coupon/:id`         | Apply a coupon to the cart         |

#### Query parameters for `GET /coupons`
- `?type=cart_wise|product_wise|bxgy` — filter by type
- `?active=true|false` — filter by active status
- `?page=1&per_page=20` — pagination (max 100 per page)

---

### Sample Payloads

#### POST /api/v1/coupons — Cart-wise
```json
{
  "coupon": {
    "coupon_type": "cart_wise",
    "code": "SAVE10",
    "details": {
      "threshold": 100,
      "discount": 10
    },
    "expires_at": "2025-12-31T23:59:59Z",
    "usage_limit": 500
  }
}
```

#### POST /api/v1/coupons — Product-wise
```json
{
  "coupon": {
    "coupon_type": "product_wise",
    "code": "PROD1OFF",
    "details": {
      "product_id": 1,
      "discount": 20
    }
  }
}
```

#### POST /api/v1/coupons — BxGy
```json
{
  "coupon": {
    "coupon_type": "bxgy",
    "code": "B3G1FREE",
    "details": {
      "buy_products": [
        { "product_id": 1, "quantity": 3 },
        { "product_id": 2, "quantity": 3 }
      ],
      "get_products": [
        { "product_id": 3, "quantity": 1 }
      ],
      "repetition_limit": 2
    }
  }
}
```

#### POST /api/v1/applicable-coupons
```json
{
  "cart": {
    "items": [
      { "product_id": 1, "quantity": 6, "price": 50 },
      { "product_id": 2, "quantity": 3, "price": 30 },
      { "product_id": 3, "quantity": 2, "price": 25 }
    ]
  }
}
```

**Response:**
```json
{
  "applicable_coupons": [
    { "coupon_id": 1, "type": "cart_wise", "code": "CART10", "discount": 45.0 },
    { "coupon_id": 3, "type": "bxgy", "code": "B3G1FREE", "discount": 50.0 }
  ]
}
```

#### POST /api/v1/apply-coupon/:id
```json
{
  "cart": {
    "items": [
      { "product_id": 1, "quantity": 6, "price": 50 },
      { "product_id": 2, "quantity": 3, "price": 30 },
      { "product_id": 3, "quantity": 2, "price": 25 }
    ]
  }
}
```

**Response:**
```json
{
  "updated_cart": {
    "items": [
      { "product_id": 1, "quantity": 6, "price": 50.0, "total_discount": 30.0 },
      { "product_id": 2, "quantity": 3, "price": 30.0, "total_discount": 0.0 },
      { "product_id": 3, "quantity": 2, "price": 25.0, "total_discount": 0.0 }
    ],
    "total_price": 440.0,
    "total_discount": 30.0,
    "final_price": 410.0
  }
}
```

---

## Coupon Types & Examples

### 1. Cart-wise Coupon
**Logic:** If `cart_total > threshold`, apply `discount`% off the entire cart.
**Discount distribution:** Spread proportionally across all cart items by line total, so per-item discounts are meaningful for receipts.

| Scenario | Cart Total | Threshold | Discount | Result |
|---|---|---|---|---|
| Total > threshold | ₹150 | ₹100 | 10% | ₹15 off |
| Total = threshold | ₹100 | ₹100 | 10% | Not applicable (strictly `>`) |
| Total < threshold | ₹80  | ₹100 | 10% | Not applicable |

### 2. Product-wise Coupon
**Logic:** Apply `discount`% off all units of `product_id` in the cart.

| Scenario | Cart | Discount | Result |
|---|---|---|---|
| Product present | Product A (qty 3, ₹50 each) | 20% | ₹30 off |
| Product absent | No Product A | 20% | Not applicable |
| Zero-price product | Product A (qty 1, ₹0) | 20% | ₹0 off (technically applicable) |

### 3. BxGy Coupon
**Logic:** Given a "buy" pool and a "get" pool, compute how many full deal cycles trigger:

```
triggers = floor(total_qualifying_buy_units / total_required_buy_quantity)
triggers = min(triggers, repetition_limit)
```

Then distribute free units from the get pool (capped by what's actually in the cart).

| Scenario | Buy Pool | Get Pool | Cart | Result |
|---|---|---|---|---|
| Basic trigger | Buy 2 of P1 | Get 1 of P3 | P1×2, P3×1 | P3 free |
| Pool (OR) logic | Buy 2 total from {P1, P2} | Get 1 of P3 | P1×1, P2×1, P3×1 | P3 free |
| Not enough buy items | Buy 2 of P1 | Get 1 of P3 | P1×1, P3×1 | Not applicable |
| Get item not in cart | Buy 2 of P1 | Get 1 of P3 | P1×2 | ₹0 discount |
| Repetition capped | Buy 2 of P1, limit 3 | Get 1 of P3 | P1×8, P3×5 | min(4,3)=3 free P3 |
| Fewer get than earned | Buy 2 of P1, limit 3 | Get 1 of P3 | P1×6, P3×2 | 2 free (capped by cart qty) |

---

## Implemented Cases

### Cart-wise
- Percentage discount when cart total exceeds threshold
- Threshold comparison is strictly greater than (`>`, not `>=`)
- Discount proportionally distributed across items for per-item visibility
- Works with multi-item carts

### Product-wise
- Percentage discount on a specific product
- Applies to all units of the product in cart (full line discount)
- Returns not applicable if product not in cart
- Other cart items unaffected

### BxGy
- Pool-based buy logic (any product from buy_products pool counts — OR logic)
- Configurable per-product quantity contribution
- Repetition limit capping
- Free items capped by actual cart quantity
- Multiple get_products (each gifted independently)
- Get product must be present in cart to be gifted

### General / Infrastructure
- Coupon expiry (`expires_at` field, `nil` = never expires)
- Usage limits (`usage_limit`) with `usage_count` tracking
- Coupon active/inactive toggle
- Auto-generated code if not provided (8-char alphanumeric)
- Paginated `GET /coupons` with `type`/`active` filters
- JSONB `details` column for flexible per-type schema
- Per-type schema validation on create/update
- Full error handling (404 Not Found, 422 Unprocessable Entity, 400 Bad Request)
- `applicable-coupons` respects expiry, active flag, and usage limit
- `apply-coupon` increments `usage_count` atomically via `increment!`

---

## Unimplemented Cases (Considered)

These cases were thought through but not implemented. The architecture (Strategy pattern + per-type applicators) is designed to support them via new `Applicator` subclasses and `details` schema extensions.

### Coupon Stacking / Combination Rules
**Problem:** When multiple coupons apply, should they stack? In what order?
Ordering matters: a 10% cart discount followed by a product discount compounds differently than the reverse. A `CouponCombiner` service and a `stacking_policy` column (`exclusive`, `additive`, `best_only`) would be needed.

### Category-wise Coupons
**Example:** "20% off all Electronics"
Products have no category information in the cart payload. Would require category data in the cart or a product catalogue service call.

### User-specific / First-order Coupons
**Example:** "WELCOME10 — only for new users, one-time use"
Requires a `coupon_usages` join table tracking `(coupon_id, user_id, used_at)`. The current `usage_count` is global, not per-user.

### Flat Amount Discounts
**Example:** "₹50 off on carts over ₹300"
Add `discount_type: flat|percentage` to details. All discounts are currently treated as percentages per the spec.

### Maximum Discount Cap
**Example:** "20% off, but max ₹200 discount"
Add `max_discount_amount` to details. Trivial to implement in each applicator.

### BxGy: AND Logic (vs current pool/OR logic)
**Example:** "Buy one each of P1 AND P2 to get P3 free" vs "Buy any 2 from {P1, P2}"
Current implementation is pool-based (OR). Add a `mode: "pool" | "and"` field to bxgy details for AND behavior.

### Tiered Discounts
**Example:** "5% off above ₹200, 10% above ₹500, 15% above ₹1000"
Requires a `tiers` array in cart_wise details.

### Coupon Schedules (time/day-based)
**Example:** "Valid only on weekends" or "Flash sale: 2pm–4pm only"
Add `valid_days`, `valid_from_hour`, `valid_to_hour` to details. Checked in `available?`.

### Free Shipping Coupon Type
A `free_shipping` type where discount equals shipping cost. Requires shipping cost in the cart payload.

### Apply-by-Code Endpoint
`/apply-coupon` currently requires the coupon `id`. An endpoint accepting `{ code: "SAVE10" }` would be more user-friendly.

---

## Assumptions

1. **Cart is stateless** — The cart is passed entirely in each API request. No server-side cart session.

2. **Prices are trusted** — Item prices in the cart payload are assumed correct. In production, prices should be validated against a product catalogue.

3. **BxGy is pool/OR logic** — `buy_products` is a pool. Any combination of products totalling the required quantity triggers the deal.

4. **BxGy: get product must be in cart** — The free item is only discounted if already in the cart. Free items are not auto-added.

5. **Cart-wise threshold is strictly greater than** — A cart total of exactly ₹100 with a ₹100 threshold does NOT qualify (`cart_total > threshold`).

6. **Product-wise applies to all units** — If a customer has 5 units of Product A and the coupon gives 20% off Product A, all 5 units are discounted.

7. **Discount is always a percentage** — `discount` fields are percentages (1–100). Flat amount discounts are not implemented.

8. **`usage_count` is global** — No per-user tracking. `usage_limit` limits total uses across all customers.

9. **One coupon per apply request** — `/apply-coupon/:id` applies a single coupon. Stacking requires multiple sequential calls.

10. **BxGy free item value = cart unit price** — The discount for a free get-product equals its `price` in the cart payload.

11. **Code auto-generation** — If `code` is not provided on creation, an 8-character uppercase alphanumeric code is generated.

---

## Limitations

1. **No product catalogue** — `product_id`s in coupons and carts are not validated against a real product table.

2. **No authentication** — Any client can create, update, or delete coupons. Production should require admin JWT/session.

3. **No per-user tracking** — Cannot implement "one per customer" or "first order only" without a `coupon_usages` table.

4. **Race condition on `usage_count`** — Two concurrent requests can both pass the limit check. Mitigation: use a DB-level `UPDATE ... WHERE usage_count < usage_limit` or advisory locks.

5. **BxGy doesn't auto-add free items** — If a customer qualifies for a free product they haven't added, the API won't add it.

6. **Floating-point rounding** — Discount amounts are rounded to 2 decimal places at each step. Proportional distribution of cart-wise discounts across many items can accumulate ±₹0.01 errors. A production system should use integer paisa.

7. **No coupon analytics** — No tracking of usage patterns, conversion rates, or revenue impact.

---
## Architecture Decisions

### Why JSONB for `details`?
Different coupon types have fundamentally different structures:

| Type           | Fields                                              |
|----------------|-----------------------------------------------------|
| `cart_wise`    | `threshold`, `discount`                             |
| `product_wise` | `product_id`, `discount`                            |
| `bxgy`         | `buy_products[]`, `get_products[]`, `repetition_limit` |

JSONB avoids a bloated single table with many nullable columns (EAV anti-pattern) while still allowing PostgreSQL indexing on specific keys if needed.

### Why a separate Applicator per coupon type? (Strategy Pattern)
Each coupon type is an interchangeable algorithm implementing the same interface (`applicable?`, `discount_amount`, `apply`). `BaseApplicator.for(coupon, cart)` acts as a factory — adding a new coupon type requires creating one new class and one `when` branch. No existing code changes (Open/Closed Principle).

### Why is Cart a Value Object?
`Cart` wraps the raw JSON payload and provides typed accessors (`find_item`, `cart_total`, `to_response`, etc.). This keeps applicators clean and the cart independently testable with no database involvement.

### Service Objects for orchestration
`ApplicableCouponsService` and `ApplyCouponService` encapsulate business logic out of controllers. Controllers only parse params, delegate to services, and serialize responses.
