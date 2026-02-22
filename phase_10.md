# Phase 10 — Admin Dashboard

## Overview
Build a comprehensive admin area for managing users, reviews, reports, verification requests, featured listings, and viewing platform-wide stats. All admin actions are logged to an audit trail.

---

## Manual Actions Required (You)

### 1. Assign yourself the admin role
After signing up with your own account, manually set your role to `admin` in Supabase:
- Go to **Supabase dashboard → Table Editor → users** (the public profile table, not `auth.users`).
- Find your row and set `role = 'admin'`.
- This only needs to be done once. All future admin assignments can be done from the admin dashboard itself.

---

## Agent Instructions

### Step 1 — Admin layout
Create `src/app/admin/layout.tsx`:
- Left sidebar navigation with links to all admin sections (see Step 2–7)
- Sidebar badges showing counts of items needing attention: pending reviews, pending reports, pending verifications
- Top bar with admin user name and sign-out link
- The middleware from Phase 2 already ensures only `admin` role can access `/admin/*`; no additional auth check needed here

### Step 2 — User management (`/admin/users`)
Create `src/app/admin/users/page.tsx`:
- Paginated table of all users (50 per page)
- Columns: Avatar, Name, Email, Role, Joined date, Status (Active / Suspended)
- Row actions:
  - **Change role**: inline dropdown (`creator | brand | agency | admin`); confirm before changing to `admin`
  - **Suspend**: sets `creator_profiles.deleted_at = NOW()` (if they are a creator) and logs to `admin_actions`
  - **Unsuspend**: clears `deleted_at`, calls `revalidatePath`, logs to `admin_actions`
  - **View profile**: opens their public creator profile in a new tab (only if they are a creator)
- Search input at the top: filter by name or email (client-side debounced or URL param)
- Role filter: All / Creator / Brand / Agency / Admin

### Step 3 — Reviews queue (`/admin/reviews`)
Already fully specified in Phase 7 Step 4.
Ensure this page is linked in the admin sidebar with a badge showing the pending count.

### Step 4 — Reports queue (`/admin/reports`)
Already fully specified in Phase 8 Step 3.
Ensure this page is linked in the admin sidebar with a badge showing the pending count.

### Step 5 — Verifications queue (`/admin/verifications`)
Already fully specified in Phase 4 Step 4.
Ensure this page is linked in the admin sidebar with a badge showing the pending count.

### Step 6 — Featured listings (`/admin/featured`)
Create `src/app/admin/featured/page.tsx`:
- Table of all `is_published = true` creator profiles
- Columns: Profile photo, Name, Country, Niche tags, Completeness score, Featured status (toggle switch)
- Toggling **Featured** updates `creator_profiles.is_featured`, calls `revalidatePath('/explore')` and `revalidatePath('/creators/[username]')`, logs to `admin_actions`
- Show a counter at the top: "X profiles currently featured"
- Filter: show featured only / show all

### Step 7 — Platform stats (`/admin/stats`)
Create `src/app/admin/stats/page.tsx`:
Metric cards (read directly from the database — no external analytics needed at this stage):
- Total registered users (broken down by role)
- Total published creator profiles
- New sign-ups in the last 7 days and 30 days
- Total reviews by status (pending / approved / rejected)
- Total reports by status (pending / dismissed / action_taken)
- Total active subscriptions (by plan: pro / agency)

Additional charts using `recharts`:
- Bar chart: new sign-ups per day over the last 30 days
- Bar chart: top 10 most selected niche tags across all creator profiles
- Bar chart: top 10 countries by creator count

Use Supabase aggregate queries and RPC functions where needed. Add a "Refresh" button to re-fetch on demand.

### Step 8 — Audit log (`/admin/audit-log`)
Create `src/app/admin/audit-log/page.tsx`:
- Paginated table of all rows in `admin_actions`, newest first (50 per page)
- Columns: Admin name, Action (human-readable), Target type, Target (linked to the relevant record where applicable), Timestamp
- Read-only — no actions on this page

Create a `logAdminAction(action, targetType, targetId, metadata?)` helper in `src/lib/adminLog.ts`.
Call this helper in every admin Server Action:
- Approve review
- Reject review
- Approve verification
- Reject verification
- Revoke verification
- Dismiss report
- Warn creator
- Suspend creator
- Unsuspend creator
- Change user role
- Toggle featured
- Any future admin action

---

## Verification

- [ ] Non-admin users (and logged-out users) cannot access any `/admin` route — they are redirected away
- [ ] Admin sidebar shows correct pending counts for reviews, reports, and verifications
- [ ] Admin can change a user's role — change is immediately reflected in their dashboard experience
- [ ] Admin can suspend a creator — their public profile returns 404 and they see the suspension banner
- [ ] Admin can unsuspend a creator — their profile becomes accessible again
- [ ] Featured toggle updates search result order in `/explore` and the creator's public profile
- [ ] Stats page numbers match manual counts in the Supabase table editor
- [ ] Every admin action (approve, reject, suspend, feature, verify, etc.) creates a row in `admin_actions`
- [ ] Audit log page displays all actions in reverse chronological order with correct details
