# Phase 1 — Project Setup

## Overview
Initialise the Next.js project, connect it to Supabase, apply the full database schema, and configure hosting on Vercel.

---

## Manual Actions Required (You)

### 1. Create a Supabase Account & Project
- Go to https://supabase.com and sign up or log in.
- Click **New Project**.
- Choose an organisation (or create one), set a project name (e.g. `content-creator-finder`), set a strong database password (save it somewhere safe), and select the region closest to your users.
- Wait for the project to provision (~2 minutes).
- Once ready, go to **Project Settings → API** and copy:
  - `Project URL` → this is `NEXT_PUBLIC_SUPABASE_URL`
  - `anon public` key → this is `NEXT_PUBLIC_SUPABASE_ANON_KEY`
  - `service_role` key → this is `SUPABASE_SERVICE_ROLE_KEY` (keep this secret, never expose to the client)
- Also copy your **Project Reference ID** from the URL: `https://supabase.com/dashboard/project/YOUR_PROJECT_REF`

### 2. Create a GitHub Repository
- Go to https://github.com and create a new repository called `content-creator-finder`.
- Set it to private.
- Push the Next.js project (created by the agent below) to this repository.

### 3. Create a Vercel Account & Connect the Repository
- Go to https://vercel.com and sign up or log in with GitHub.
- Click **Add New → Project**.
- Import your GitHub repository.
- On the configuration screen, **add all environment variables** from `AGENTS.md` before deploying.
- Note your production URL — set it as `NEXT_PUBLIC_SITE_URL`.

### 4. Install Supabase CLI (your local machine)
```bash
brew install supabase/tap/supabase
```
Then link your local project to the remote Supabase project:
```bash
supabase login
supabase link --project-ref YOUR_PROJECT_REF
```

---

## Agent Instructions

### Step 1 — Initialise the Next.js project
```bash
npx create-next-app@latest . --typescript --tailwind --eslint --app --src-dir --import-alias "@/*"
```

### Step 2 — Install core dependencies
```bash
npm install @supabase/supabase-js @supabase/ssr
npm install -D supabase
```

### Step 3 — Create `.env.local`
Create `.env.local` in the project root with all variables listed in `AGENTS.md`. Do not commit this file.
Ensure `.env.local` is present in `.gitignore` (Next.js adds it by default).

### Step 4 — Set up Supabase client helpers
Create the following files:
- `src/lib/supabase/client.ts` — browser client using `createBrowserClient`
- `src/lib/supabase/server.ts` — server client using `createServerClient` (reads cookies from the request)
- `src/lib/supabase/middleware.ts` — middleware client for refreshing sessions on every request

### Step 5 — Create database migrations
Create migration files in `supabase/migrations/` for all tables:

**`users` profile extension** (extends Supabase `auth.users`):
- `id` (UUID, FK to auth.users), `role` (enum: `creator | brand | agency | admin`), `display_name`, `avatar_url`, `created_at`

**`creator_profiles`**:
- `id`, `user_id` (FK), `display_name`, `username` (unique), `bio`, `country`, `city`, `languages` (text[])
- `content_types` (text[]), `audience_age_range`, `audience_gender_split`, `audience_location`
- `contact_email`, `booking_url`, `show_contact_publicly` (boolean)
- `is_featured` (boolean, default false), `is_verified` (boolean, default false), `is_published` (boolean, default false)
- `profile_completeness_score` (integer, default 0)
- `deleted_at` (timestamptz, nullable), `created_at`, `updated_at`

**`social_accounts`**:
- `id`, `creator_id` (FK → creator_profiles), `platform` (enum: `youtube | instagram | tiktok | twitch`)
- `username`, `profile_url`, `follower_count` (bigint), `created_at`

**`portfolio_items`**:
- `id`, `creator_id` (FK), `title`, `description`, `media_url`, `type` (enum: `image | video | link`), `order` (integer), `created_at`

**`reviews`**:
- `id`, `reviewer_id` (FK → users), `creator_id` (FK → creator_profiles), `rating` (smallint 1–5), `body` (text)
- `status` (enum: `pending | approved | rejected`), `created_at`
- Unique constraint on `(reviewer_id, creator_id)`

**`reports`**:
- `id`, `reporter_id` (FK → users), `creator_id` (FK → creator_profiles)
- `reason` (enum: `false_follower_count | fake_profile | inappropriate_content | spam | impersonation | other`)
- `details` (text, nullable), `status` (enum: `pending | reviewed | dismissed | action_taken`)
- `created_at`, `reviewed_by` (FK → users, nullable), `reviewed_at` (nullable)
- Unique constraint on `(reporter_id, creator_id)` WHERE `status = 'pending'`

**`verification_requests`**:
- `id`, `creator_id` (FK), `submitted_links` (text[]), `note` (text, nullable)
- `status` (enum: `pending | approved | rejected`), `created_at`, `reviewed_by` (nullable), `reviewed_at` (nullable)

**`saved_creators`**:
- `id`, `user_id` (FK → users), `creator_id` (FK → creator_profiles), `created_at`
- Unique constraint on `(user_id, creator_id)`

**`saved_searches`**:
- `id`, `user_id` (FK → users), `name` (text), `filters` (JSONB), `created_at`

**`subscriptions`**:
- `id`, `user_id` (FK → users), `plan` (enum: `free | pro | agency`), `stripe_customer_id`, `stripe_subscription_id`
- `status` (text), `expires_at` (timestamptz), `created_at`, `updated_at`

**`admin_actions`**:
- `id`, `admin_id` (FK → users), `action` (text), `target_type` (text), `target_id` (text), `metadata` (JSONB, nullable), `created_at`

### Step 6 — Add database indexes
Add indexes on columns used in search filters:
- `creator_profiles(country)`, `creator_profiles(is_published)`, `creator_profiles(is_featured)`, `creator_profiles(is_verified)`
- `creator_profiles(profile_completeness_score)`
- `social_accounts(creator_id)`, `social_accounts(platform)`
- GIN index on `creator_profiles(content_types)` for array search

### Step 7 — Configure RLS policies
Enable RLS on every table. Key policies:
- `creator_profiles`: owners can SELECT/UPDATE their own row; public can SELECT where `is_published = true AND deleted_at IS NULL`
- `social_accounts`: owners can INSERT/UPDATE/DELETE their own rows; public can SELECT if the profile is published
- `reviews`: authenticated users can INSERT (own rows); public can SELECT where `status = 'approved'`; admins can UPDATE status
- `reports`: authenticated users can INSERT; only admins can SELECT/UPDATE
- `subscriptions`: users can SELECT their own row; only service role can INSERT/UPDATE

### Step 8 — Apply migrations
```bash
supabase db push
```

### Step 9 — Generate TypeScript types
```bash
npx supabase gen types typescript --project-id YOUR_PROJECT_REF > src/types/supabase.ts
```
Regenerate this file after every future migration.

### Step 10 — Set up `middleware.ts`
Create `middleware.ts` in the project root to refresh Supabase auth sessions on every request using the middleware client.
Configure the matcher to run on all routes except static files and `_next`.

---

## Verification

- [ ] `npm run dev` starts without errors at `http://localhost:3000`
- [ ] All tables are visible in the Supabase dashboard under **Table Editor**
- [ ] RLS is enabled on every table (check **Authentication → Policies**)
- [ ] `src/types/supabase.ts` exists and contains type definitions for all tables
- [ ] `supabase/seed.sql` exists and covers all tables with realistic data
- [ ] `.env.local` is not committed to git
- [ ] Vercel deployment succeeds with no build errors
- [ ] All environment variables are set in the Vercel dashboard
