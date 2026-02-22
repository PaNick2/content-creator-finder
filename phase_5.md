# Phase 5 — Search & Discovery

## Overview
Build the public `/explore` search and filter page, implement ranking logic, and add saved creators and saved searches functionality.

---

## Manual Actions Required (You)
None — this phase is fully implemented by the agent.

---

## Agent Instructions

### Step 1 — `/explore` page layout
Create `src/app/explore/page.tsx` as a Server Component.
Layout:
- **Left sidebar** (desktop): filter panel (collapsible on mobile)
- **Main area**: responsive grid of creator cards (3 columns desktop, 2 tablet, 1 mobile)
- **Header bar**: result count + active filter chips + "Clear all" button

Filters are driven entirely by URL search params (e.g. `/explore?country=GB&platform=youtube&min_followers=10000`).
This makes filtered searches shareable via URL and bookmarkable — do not use local state for filters.

### Step 2 — Filter panel
Build `src/components/FilterPanel.tsx` as a client component that reads and writes URL search params:
- **Country**: searchable dropdown (ISO country list)
- **City**: text input (debounced)
- **Platform**: multi-select checkboxes (YouTube, Instagram, TikTok, Twitch)
- **Follower count range**: dual-handle range slider with manual input fallback (min/max)
- **Content type / niche**: multi-select tag list matching the tags from Phase 3
- **Minimum rating**: clickable star selector (1–5)
- **Verified only**: toggle switch
- **Featured only**: toggle switch
- **Clear all filters** button at the bottom

Each input updates the URL immediately without a full page navigation (use `router.push` with shallow routing or `useSearchParams` + `useRouter`).

### Step 3 — Search query
Create `src/lib/search.ts` with a `searchCreators(filters, cursor?)` function:
- Queries `creator_profiles` joined with `social_accounts` and a review average subquery
- Applies each active filter conditionally:
  - Country: `.eq('country', filters.country)`
  - Platform: join with `social_accounts` and filter on platform
  - Follower range: filter `social_accounts.follower_count` between min and max
  - Content types: `.contains('content_types', filters.contentTypes)` (GIN index)
  - Min rating: filter on computed average
  - Verified only: `.eq('is_verified', true)`
  - Featured only: `.eq('is_featured', true)`
- Always excludes: `is_published = false`, `deleted_at IS NOT NULL`
- Ordering: `is_featured DESC`, `is_verified DESC`, `profile_completeness_score DESC`, `avg_rating DESC`
- Returns 24 results per page using cursor-based pagination via `.range()`

### Step 4 — Creator card component
Create `src/components/CreatorCard.tsx`:
- Profile photo (with fallback initials avatar)
- Display name + verified badge icon if applicable
- "Featured" ribbon in top corner if `is_featured = true`
- Country flag + country name, city
- Top 3 niche tags (truncate if more)
- Social platform icons with follower counts (formatted: 1.2M, 45K)
- Star rating + review count (`4.8 ★ (12 reviews)`)
- Bookmark icon (filled if saved, outline if not) — visible only to logged-in users; triggers save/unsave

### Step 5 — Saved creators
Create `src/actions/saved.ts` with `toggleSaveCreator(creatorId)`:
- If a row exists in `saved_creators` for the current user + creator, delete it
- If no row exists, insert one
- Return the new saved state

Use optimistic UI in `CreatorCard.tsx`: toggle the bookmark icon instantly and revert if the Server Action fails.

Create `src/app/dashboard/saved/page.tsx`:
- Displays all saved creators as a grid of `CreatorCard` components
- Empty state: "You haven't saved any creators yet. Browse /explore to find some."

### Step 6 — Saved searches
Add a **"Save this search"** button in the filter panel header (visible to logged-in users only).
Clicking opens a small popover with a name field.
On save: Server Action inserts current URL search params as JSONB into `saved_searches`.

On the `/dashboard/saved` page, add a **Saved Searches** section:
- Lists saved searches by name
- Clicking one navigates to `/explore` with those params restored
- Each item has a delete button

### Step 7 — Pagination
At the bottom of the creator grid, show a **"Load more"** button (not page numbers).
On click: fetch the next 24 creators using the cursor from the last result.
Append new cards to the existing grid without replacing it (client-side state).
Hide the "Load more" button when there are no more results.

---

## Verification

- [ ] `/explore` with no filters shows all published, non-deleted creators in correct ranking order (featured → verified → completeness → rating)
- [ ] Each filter correctly narrows results; combining multiple filters works correctly
- [ ] URL params update when filters change; pasting the URL into a new tab restores the same filters
- [ ] Follower count range slider filters correctly using self-reported counts
- [ ] Creator card shows correct data including formatted follower counts
- [ ] Bookmarking a creator toggles immediately (optimistic UI) and persists after page refresh
- [ ] `/dashboard/saved` shows all saved creators
- [ ] Saved search re-applies all filters correctly when clicked
- [ ] "Load more" appends the next batch without duplicates
- [ ] Suspended or unpublished creators do not appear in results
