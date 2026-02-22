# Phase 9 — Monetization

## Overview
Integrate Stripe for paid subscription plans (`pro` and `agency`). Define plan limits, build the pricing and billing pages, and enforce feature gating throughout the app.

---

## Manual Actions Required (You)

### 1. Create a Stripe Account
- Go to https://stripe.com and sign up or log in.
- Make sure you are in **Test mode** (toggle in the top-right of the Stripe dashboard) for development.
- Go to **Developers → API Keys** and copy:
  - **Publishable key** → `NEXT_PUBLIC_STRIPE_PUBLISHABLE_KEY`
  - **Secret key** → `STRIPE_SECRET_KEY`

### 2. Create Products & Prices in Stripe
- Go to **Products → Add product**.
- Create two products:
  - **Pro** — for individual brands. Set a monthly recurring price (e.g. $29/month). Copy the **Price ID** (starts with `price_...`) → `STRIPE_PRO_PRICE_ID`
  - **Agency** — for agencies. Set a monthly recurring price (e.g. $79/month). Copy the **Price ID** → `STRIPE_AGENCY_PRICE_ID`
- Add both Price IDs to `.env.local` and to the Vercel environment variables.

### 3. Set up Stripe Webhook
- In the Stripe dashboard, go to **Developers → Webhooks → Add endpoint**.
- **Endpoint URL**: `https://yoursite.com/api/webhooks/stripe`
- **Events to listen for**: `checkout.session.completed`, `customer.subscription.updated`, `customer.subscription.deleted`
- Copy the **Signing secret** → `STRIPE_WEBHOOK_SECRET`
- **For local development**: install the Stripe CLI and run:
  ```bash
  stripe listen --forward-to localhost:3000/api/webhooks/stripe
  ```
  This will give you a local webhook signing secret — use it in `.env.local` during development.

### 4. Enable Stripe Customer Portal
- In the Stripe dashboard, go to **Settings → Billing → Customer portal**.
- Enable it and configure which actions customers can take (cancel, upgrade, download invoices).
- Set the return URL to `https://yoursite.com/dashboard/billing`.

---

## Agent Instructions

### Step 1 — Plan limits
Create `src/lib/plans.ts` defining limits per plan:
```ts
export const PLAN_LIMITS = {
  free: {
    savedCreators: 10,
    savedSearches: 5,
    canUseFollowerFilter: false,
    canSeeContactInfo: false,
  },
  pro: {
    savedCreators: Infinity,
    savedSearches: Infinity,
    canUseFollowerFilter: true,
    canSeeContactInfo: true,
  },
  agency: {
    savedCreators: Infinity,
    savedSearches: Infinity,
    canUseFollowerFilter: true,
    canSeeContactInfo: true,
  },
}
```

Create a `getUserPlan(userId)` helper in `src/lib/plans.ts` that reads from the `subscriptions` table.

### Step 2 — `/pricing` page
Create `src/app/pricing/page.tsx` as a public Server Component.
Render a comparison table with three columns: Free, Pro, Agency.
Each column shows: price, feature list, and a CTA button.
- Free: "Get started" → `/sign-up`
- Pro: "Upgrade to Pro" → triggers Checkout (Step 3)
- Agency: "Upgrade to Agency" → triggers Checkout (Step 3)

Highlight the Pro plan as "Most popular".

### Step 3 — Stripe Checkout Server Action
Create `src/actions/billing.ts` with `createCheckoutSession(priceId: string)`:
1. Get the current user from Supabase session
2. Create a Stripe Checkout Session:
   - `mode: 'subscription'`
   - `line_items`: the given priceId
   - `customer_email`: user's email (pre-fills the Stripe form)
   - `metadata: { userId: user.id }` (used in webhook to link subscription to user)
   - `success_url`: `/dashboard/billing?success=true`
   - `cancel_url`: `/pricing`
3. Redirect the user to `session.url`

### Step 4 — Stripe Webhook handler
Create `src/app/api/webhooks/stripe/route.ts` as a `POST` Route Handler:
1. Read the raw request body and verify the signature using `stripe.webhooks.constructEvent()` with `STRIPE_WEBHOOK_SECRET`
2. Return 400 if verification fails
3. Handle events:
   - `checkout.session.completed`: upsert a row in `subscriptions` — set `plan` based on the priceId in metadata, `status: active`, `stripe_customer_id`, `stripe_subscription_id`
   - `customer.subscription.updated`: update `status` and `expires_at` for the matching `stripe_subscription_id`
   - `customer.subscription.deleted`: set `status: cancelled` and clear `expires_at`
4. Return 200 after handling

**Important**: this route must use the raw request body, not the parsed JSON body. Use `await request.text()` before passing to Stripe.

### Step 5 — `/dashboard/billing` page
Create `src/app/dashboard/billing/page.tsx`:
- Current plan name and status (read from `subscriptions` table)
- If on Free: show upgrade prompt with links to `/pricing`
- If on Pro or Agency: show next billing date (fetched from Stripe API using `stripe_subscription_id`), and a "Manage subscription" button that calls the Customer Portal action (Step 6)
- If `?success=true` in URL params: show a success banner "Your plan has been upgraded!"

### Step 6 — Stripe Customer Portal Server Action
Add `createPortalSession()` to `src/actions/billing.ts`:
1. Get the user's `stripe_customer_id` from `subscriptions`
2. Create a Stripe Billing Portal session
3. Redirect to `session.url`

This handles upgrades, downgrades, cancellations, and invoice history — no custom UI required.

### Step 7 — Enforce plan limits
Gate restricted features:
- **Follower range filter** (Phase 5): if `canUseFollowerFilter = false`, render the filter as greyed out with a tooltip "Available on Pro plan" and a link to `/pricing`
- **Save creator** (Phase 5): in the `toggleSaveCreator` Server Action, if the user is on Free and already has 10 saved creators, return an error. Show an upgrade prompt modal in the UI.
- **Contact info** (Phase 6): on the public creator profile, show contact details only if the viewer's plan has `canSeeContactInfo = true`. Others see a blurred/locked state with "Upgrade to Pro to see contact info."

---

## Verification

- [ ] `/pricing` page renders with correct plan details and prices
- [ ] Clicking "Upgrade to Pro" redirects to Stripe Checkout in test mode
- [ ] Completing checkout with Stripe test card `4242 4242 4242 4242` triggers the webhook
- [ ] Webhook handler updates the `subscriptions` table to `status: active`
- [ ] `/dashboard/billing` shows correct plan name after upgrade
- [ ] "Manage subscription" opens the Stripe Customer Portal
- [ ] Cancelling via Customer Portal triggers the `customer.subscription.deleted` webhook and updates `status: cancelled`
- [ ] Free user hitting the 10 saved creator limit sees the upgrade prompt
- [ ] Follower range filter is locked/greyed out for free users
- [ ] Contact info is locked for free users on the public profile page
- [ ] Test all webhook events locally using the Stripe CLI
