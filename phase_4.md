# Phase 4 — Trust & Quality

## Overview
Implement the admin-grantable verified badge and the "Claim this profile" impersonation challenge flow, to establish creator credibility without relying on automated social API verification.

---

## Manual Actions Required (You)
None — this phase is fully implemented by the agent.

---

## Agent Instructions

### Step 1 — Verified badge display
Add a verified badge icon (a blue checkmark, using an SVG or icon library) next to the creator's name on:
- Their public creator profile page (`/creators/[username]`)
- Creator cards in the `/explore` search results

Only render the badge when `creator_profiles.is_verified = true`.
Add a tooltip on hover: "This creator has been verified by our team."

### Step 2 — `verification_requests` migration
The `verification_requests` table was included in the Phase 1 migration. Confirm it exists with these columns:
- `id`, `creator_id` (FK → creator_profiles), `submitted_links` (text[]), `note` (text, nullable)
- `status` (enum: `pending | approved | rejected`)
- `created_at`, `reviewed_by` (FK → users, nullable), `reviewed_at` (nullable)

Add RLS: creators can INSERT and SELECT their own rows; admins can SELECT/UPDATE all rows.

### Step 3 — Verification application form
Create `src/app/dashboard/creator/apply-verification/page.tsx`:
- Shown in the creator dashboard sidebar/menu
- If the creator already has a pending request, show a read-only "Your application is under review" banner with the submission date — disable the form
- If previously rejected, show the rejection date and allow resubmission
- Form fields:
  - Links to social profiles as proof (up to 4 URL inputs, at least 1 required)
  - Optional note to the admin (textarea, max 300 characters)
- On submit: Server Action inserts into `verification_requests` with `status: pending`
- Show success state after submission

### Step 4 — Admin verification queue
Create `src/app/admin/verifications/page.tsx`:
- Table of all `pending` verification requests, oldest first
- Columns: Creator name (linked to their public profile), submitted links, note, submitted date
- Two action buttons per row:
  - **Approve**: sets `creator_profiles.is_verified = true`, sets request `status: approved`, logs to `admin_actions`, calls `revalidatePath` on the creator's public profile
  - **Reject**: sets request `status: rejected`, logs to `admin_actions`

### Step 5 — Revoke verification
In the admin user management screen (Phase 10), add a **Revoke Verification** button on creator rows.
Clicking it sets `creator_profiles.is_verified = false` and logs to `admin_actions`.

### Step 6 — "Claim this profile" flow
On the public creator profile page, add a small secondary link below the profile: "Is this your profile? Claim it."
- Only visible to logged-in users who **do not** own the profile.
- Clicking opens a modal with:
  - Explanation: "Use this if you believe this profile belongs to you and was created by someone else."
  - **Reason** field (pre-filled: "This is my profile and I did not create it")
  - **Links** field: URLs proving ownership (at least 1 required)
- On submit: Server Action inserts into `reports` with `reason: impersonation` and `status: pending`
- Show confirmation: "Your claim has been submitted. Our team will review it within 48 hours."

In `/admin/reports` (Phase 8), impersonation reports must be visually distinct (e.g. highlighted row, separate tab) from standard reports.

---

## Verification

- [ ] Verified badge appears on the public profile and search cards when `is_verified = true`
- [ ] Verified badge is absent when `is_verified = false`
- [ ] Verification form submits and shows "under review" state; form is disabled while pending
- [ ] Admin can approve a verification — badge appears on the creator's public profile (ISR revalidated)
- [ ] Admin can reject a verification — creator sees rejected status and can reapply
- [ ] "Claim this profile" link is hidden from the profile owner and from logged-out users
- [ ] Submitting a claim creates a `reports` row with `reason: impersonation`
