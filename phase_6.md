# Phase 6 — Public Profiles & SEO

## Overview
Make every creator profile page SEO-optimised with dynamic metadata, JSON-LD structured data, an auto-generated sitemap, and ISR caching. Good SEO is core to the platform's growth engine.

---

## Manual Actions Required (You)
None — this phase is fully implemented by the agent.

### Optional: Submit sitemap to Google
Once the site is live:
- Go to https://search.google.com/search-console
- Add your property and verify ownership
- Submit `https://yoursite.com/sitemap.xml` under **Sitemaps**

---

## Agent Instructions

### Step 1 — Public profile page `/creators/[username]`
Create `src/app/creators/[username]/page.tsx` as a Server Component.
Fetch creator data server-side using the Supabase server client.
Return `notFound()` if:
- No profile exists for the username
- `is_published = false`
- `deleted_at IS NOT NULL`

Page sections (in order):
1. **Header**: profile photo, display name, verified badge (if applicable), featured badge (if applicable), country/city, niche tags
2. **Social accounts**: platform icon + username (linked to platform URL) + formatted follower count, per platform
3. **About**: bio text
4. **Portfolio**: media gallery (images/videos/links in a masonry or grid layout)
5. **Reviews**: average star rating, review count, list of approved reviews
6. **Contact / Booking**: shown only if `show_contact_publicly = true`
7. **Actions** (for logged-in users who don't own the profile):
   - Bookmark button (save/unsave)
   - "Report this profile" button
8. **Claim this profile** link (Phase 4) — for logged-in non-owners

### Step 2 — `generateMetadata`
Export a `generateMetadata({ params })` async function from the page:
- `title`: `{display_name} — {top niche tag} Creator | YourSiteName`
- `description`: First 155 characters of the creator's bio. Fallback if no bio: `"{display_name} is a {content_types[0]} content creator from {country} on {platforms}."`
- `openGraph`:
  - `title` and `description` as above
  - `images`: creator profile photo URL
  - `url`: full public profile URL using `NEXT_PUBLIC_SITE_URL`
  - `type`: `profile`
- `twitter`:
  - `card`: `summary_large_image`
  - `title` and `description` as above
  - `images`: profile photo URL
- `alternates.canonical`: full profile URL

### Step 3 — JSON-LD structured data
Create a `src/components/CreatorJsonLd.tsx` server component that renders a `<script type="application/ld+json">` tag:
```json
{
  "@context": "https://schema.org",
  "@type": "Person",
  "name": "{display_name}",
  "description": "{bio}",
  "image": "{profile_photo_url}",
  "url": "{full_profile_url}",
  "address": {
    "@type": "PostalAddress",
    "addressCountry": "{country}"
  },
  "sameAs": ["{youtube_url}", "{instagram_url}", "{tiktok_url}", "{twitch_url}"]
}
```
Only include `sameAs` entries for platforms the creator has linked.
Inject this component in the profile page layout.

### Step 4 — ISR caching
Add the following exports to the creator profile page:
```ts
export const revalidate = 3600 // revalidate every 1 hour
```
Add to the `/explore` page:
```ts
export const revalidate = 43200 // revalidate every 12 hours
```
When an admin approves a review, verifies a creator, or suspends a creator, call `revalidatePath('/creators/[username]')` immediately to bust the cache.

### Step 5 — Sitemap
Create `src/app/sitemap.ts` using Next.js native sitemap support:
- Query all `creator_profiles` where `is_published = true AND deleted_at IS NULL`
- Return an array of sitemap entries:
  ```ts
  {
    url: `${process.env.NEXT_PUBLIC_SITE_URL}/creators/${username}`,
    lastModified: updated_at,
    changeFrequency: 'weekly',
    priority: 0.8,
  }
  ```
- Also include static pages: `/` (priority 1.0), `/explore` (priority 0.9), `/pricing` (priority 0.6)

### Step 6 — `robots.txt`
Create `src/app/robots.ts` using Next.js native robots support:
```ts
{
  rules: {
    userAgent: '*',
    allow: '/',
    disallow: ['/dashboard', '/admin', '/api', '/auth'],
  },
  sitemap: `${process.env.NEXT_PUBLIC_SITE_URL}/sitemap.xml`,
}
```

### Step 7 — Global metadata defaults
In `src/app/layout.tsx`, set a `metadata` export with:
- `metadataBase`: `new URL(process.env.NEXT_PUBLIC_SITE_URL)`
- Default `title` with a template: `{ default: 'YourSiteName', template: '%s | YourSiteName' }`
- Default `description`
- Default `openGraph.images`: site logo/OG image

---

## Verification

- [ ] View page source of `/creators/[username]` — confirm correct `<title>`, `<meta name="description">`, and OG tags
- [ ] Paste a creator URL into https://opengraph.xyz — confirm OG image and description render correctly
- [ ] Paste a creator URL into https://validator.schema.org — confirm JSON-LD is valid with no errors
- [ ] Visit `/sitemap.xml` — confirm all published creator URLs appear; unpublished do not
- [ ] Visit `/robots.txt` — confirm `/admin` and `/dashboard` are disallowed
- [ ] Unpublished or soft-deleted creator profile returns 404
- [ ] After admin verifies a creator, their public profile reflects the badge within seconds (ISR revalidation working)
