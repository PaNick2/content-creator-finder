# Phase 8 — Reports

## Overview
Allow logged-in users to report creator profiles for false data, fake profiles, or other violations. Reports are reviewed by admins who can dismiss, warn, or suspend the creator.

---

## Manual Actions Required (You)
None — this phase is fully implemented by the agent.

---

## Agent Instructions

### Step 1 — Report button on public profile
Add a **"Report this profile"** button to the public creator profile page (`/creators/[username]`).
- Only visible to logged-in users who **do not** own the profile
- Hidden from logged-out visitors
- Positioned below the contact section or in a secondary actions area (not prominent — it should not distract from the profile content)

### Step 2 — Report modal
Clicking the button opens a modal without navigating away from the profile page.

Form fields:
- **Reason** (required, select dropdown):
  - False follower count
  - Fake profile
  - Inappropriate content
  - Spam
  - Impersonation *(Note: this same reason is also used by the "Claim this profile" flow from Phase 4)*
  - Other
- **Details** (optional, textarea, max 500 characters with character counter)
- **Submit** and **Cancel** buttons

On submit: Server Action in `src/actions/reports.ts`:
1. Check if an open (`status: pending`) report already exists for this `reporter_id + creator_id` combination
2. If yes: close the modal and show a toast notification: "You have already reported this profile. Our team will review it shortly."
3. If no: insert into `reports` with `status: pending`, close the modal, show toast: "Report submitted. Our team will review it."

### Step 3 — Admin reports queue
Create `src/app/admin/reports/page.tsx` with two tabs:

**Tab 1: Standard Reports**
Lists all reports where `reason != 'impersonation'`, ordered by `created_at ASC` (oldest first).
Columns: Reporter name, Creator name (linked to public profile), Reason, Details (truncated/expandable), Submitted date, Status.
Action buttons:
- **Dismiss**: sets `status: dismissed`, logs to `admin_actions`
- **Warn creator**: sets `status: action_taken`, logs to `admin_actions` (stub email warning for now — add a comment in the code marking where a real email trigger should go in future)
- **Suspend creator**: sets `status: action_taken`, sets `creator_profiles.deleted_at = NOW()`, calls `revalidatePath` on the creator's profile and `/explore`, logs to `admin_actions`

**Tab 2: Impersonation Claims**
Lists all reports where `reason = 'impersonation'`.
Same columns and actions, but displayed with a distinct background colour to indicate higher severity.
Each row also shows a direct link to the relevant profile for quick inspection.

Show a total pending count badge in the admin sidebar tab.

### Step 4 — Suspended creator handling
When `creator_profiles.deleted_at` is set (by a suspension or any other means):
- The public profile page (`/creators/[username]`) returns `notFound()` (already handled in Phase 6 Step 1)
- The creator is excluded from all search results (already handled in Phase 5 Step 3)
- ISR cache is busted immediately via `revalidatePath` (Step 3 above)
- When the suspended creator next visits their dashboard, show a full-page banner:
  > "Your account has been suspended due to a violation of our community guidelines. If you believe this is a mistake, please contact support."
- The creator cannot edit or publish their profile while suspended (Server Actions should check `deleted_at` before allowing mutations)

### Step 5 — Unsuspend a creator
In the admin user management screen (Phase 10), add an **Unsuspend** action that:
- Clears `creator_profiles.deleted_at` (sets to NULL)
- Logs to `admin_actions`
- Calls `revalidatePath` on the creator's profile page

---

## Verification

- [ ] Report button is hidden from profile owners and logged-out users
- [ ] Report modal opens without navigating away; all reason options are present
- [ ] Submitting a report inserts a `pending` row in `reports`
- [ ] Submitting a second report for the same creator (while one is pending) shows the "already reported" toast and does not insert a duplicate
- [ ] Admin sees pending reports in the Standard tab
- [ ] Impersonation claims appear in the separate Impersonation tab
- [ ] Admin dismiss action sets `status: dismissed`
- [ ] Admin suspend action sets `deleted_at` on the creator profile
- [ ] Suspended creator's public profile returns 404 immediately after suspension
- [ ] Suspended creator sees the suspension banner in their dashboard
- [ ] Suspended creator cannot publish or edit their profile
