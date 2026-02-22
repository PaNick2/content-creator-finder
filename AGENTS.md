# Agent Instructions

This file defines the rules all coding agents must follow when working on this project.
If a new rule or convention is discovered during implementation, **update this file immediately** before continuing.

---

## General Rules

- Always read this file before starting any task.
- Never hard-code secrets, API keys, or credentials. All secrets go in `.env.local` and are referenced via `process.env`.
- Never delete data permanently. Use soft deletes (`deleted_at` timestamp) for all user-facing records.
- Always write TypeScript. No plain `.js` files except config files that explicitly require it (e.g. `tailwind.config.js`).
- Use the Next.js 14 App Router. Do not use the Pages Router.
- Use Server Actions for form submissions and mutations. Avoid creating API routes unless strictly necessary (e.g. webhooks, cron endpoints).
- All database access goes through `supabase-js`. Never write raw SQL in application code — only inside Supabase migration files.
- Follow the file structure conventions set up in Phase 1. Do not reorganise folders without updating this file.
- Every database table must have RLS (Row-Level Security) enabled. Never disable RLS.
- Always check for an existing implementation before creating a new utility, hook, or component.
- After completing any phase, run the verification steps listed in that phase's `.md` file before marking it done.

---

## Code Style

- Use named exports, not default exports, for components and utilities.
- Component files live in `src/components/`. Shared UI primitives live in `src/components/ui/`.
- Page files live in `src/app/`. Each route gets its own folder.
- Database types are generated from Supabase and live in `src/types/supabase.ts`. Regenerate after every migration.
- Server Actions live in `src/actions/`. One file per domain (e.g. `src/actions/reviews.ts`).
- Utility functions live in `src/lib/`.
- Always handle loading and error states in UI components.

---

## Database Rules

- All migrations live in `supabase/migrations/`. Never modify the database schema manually via the Supabase dashboard — always use migration files.
- Every table must have `created_at TIMESTAMPTZ DEFAULT NOW()`.
- User-facing content tables must have `deleted_at TIMESTAMPTZ DEFAULT NULL` for soft deletes.
- Foreign keys must have explicit `ON DELETE` behaviour defined.
- Every time a new migration is created, the seed file at `supabase/seed.sql` must be updated to include realistic sample data for the new tables. Seed data must cover multiple roles and edge cases (e.g. published + unpublished profiles, pending + approved reviews, free + paid subscriptions).

---

## SEO Rules

- Every public-facing page must export a `generateMetadata` function.
- Creator profile pages must include JSON-LD structured data.
- The sitemap at `/sitemap.xml` must be kept up to date as new public routes are added.

---

## When to Update This File

Update this file when:
- A new library or tool is added to the project (add usage conventions).
- A new folder or architectural pattern is introduced.
- A bug is found that reveals a missing rule or convention.
- A new environment variable is required (document its purpose here, not the value).
- A phase is completed and a lesson was learned that should apply globally.

---

## Environment Variables

| Variable | Purpose |
|---|---|
| `NEXT_PUBLIC_SUPABASE_URL` | Supabase project URL |
| `NEXT_PUBLIC_SUPABASE_ANON_KEY` | Supabase **publishable** key (formerly anon key — safe to expose in the browser) |
| `SUPABASE_SERVICE_ROLE_KEY` | Supabase **secret** key (formerly service_role key — server-only, never expose to client) |
| `STRIPE_SECRET_KEY` | Stripe secret key (server-only) |
| `NEXT_PUBLIC_STRIPE_PUBLISHABLE_KEY` | Stripe publishable key |
| `STRIPE_WEBHOOK_SECRET` | Stripe webhook signing secret |
| `STRIPE_PRO_PRICE_ID` | Stripe Price ID for the Pro plan |
| `STRIPE_AGENCY_PRICE_ID` | Stripe Price ID for the Agency plan |
| `NEXT_PUBLIC_SITE_URL` | Full public URL of the site (e.g. https://yoursite.com) |
