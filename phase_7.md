# Phase 7 — Reviews

## Overview
Allow any logged-in user to submit a review on a creator's profile. Reviews are moderated by admins before appearing publicly.

---

## Manual Actions Required (You)
None — this phase is fully implemented by the agent.

---

## Agent Instructions

### Step 1 — Review submission form
On the public creator profile page, render a "Leave a review" section for logged-in users who **do not** own the profile.

If the user has already submitted a review for this creator (any status), show their existing review in read-only mode instead of the form.

Form fields:
- **Star rating** (1–5, required): rendered as interactive star icons
- **Written review** (textarea, min 20 characters, max 1000 characters, required)
- Character count indicator below the textarea

On submit:
- Server Action in `src/actions/reviews.ts` inserts into `reviews` with `status: pending`
- Show inline confirmation: "Thank you! Your review has been submitted and is pending approval."
- The form is replaced by the read-only "pending" state

Enforce uniqueness via the `(reviewer_id, creator_id)` unique constraint already on the table. Handle the constraint violation gracefully in the Server Action and return a user-friendly error.

### Step 2 — Display approved reviews
In the reviews section of the public creator profile, render all reviews where `status = 'approved'`, ordered by `created_at DESC`.

Each review shows:
- Reviewer profile photo (or initials fallback) and display name
- Star rating (visual filled/empty stars)
- Review body text
- Relative date (e.g. "3 days ago")

If no approved reviews exist, show: "No reviews yet. Be the first to leave one."

### Step 3 — Average rating view
Create a Postgres view `creator_rating_summary` (add a migration):
```sql
CREATE VIEW creator_rating_summary AS
SELECT
  creator_id,
  ROUND(AVG(rating)::numeric, 1) AS avg_rating,
  COUNT(*) AS review_count
FROM reviews
WHERE status = 'approved'
GROUP BY creator_id;
```

Use this view in:
- The creator profile header: display `4.8 ★ (12 reviews)` below the display name
- The `CreatorCard` component in search results

Regenerate `src/types/supabase.ts` after adding this view.

### Step 4 — Admin review queue
Create `src/app/admin/reviews/page.tsx`:
- Table of all `pending` reviews, ordered oldest first (to process in order)
- Columns: Reviewer name, Creator name (linked to public profile), Star rating, Review text (truncated with expand), Submitted date
- Action buttons per row:
  - **Approve**: sets `status: approved`, calls `revalidatePath('/creators/[username]')` to update ISR cache, logs to `admin_actions`
  - **Reject**: sets `status: rejected`, logs to `admin_actions`
- Show a count of pending reviews in the admin sidebar badge

---

## Verification

- [ ] Logged-in user can submit a review; row appears in `reviews` table with `status: pending`
- [ ] Submitting a second review for the same creator shows the existing review instead of the form
- [ ] Profile owner does not see the review form on their own profile
- [ ] Logged-out users do not see the review form
- [ ] Admin review queue lists pending reviews
- [ ] Admin approves a review → it appears on the public profile immediately (ISR revalidated)
- [ ] Admin rejects a review → it does not appear publicly
- [ ] `creator_rating_summary` view returns correct average and count after approval
- [ ] Average rating on the `CreatorCard` updates after a new review is approved
