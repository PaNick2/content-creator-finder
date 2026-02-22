# Phase 3 — Creator Profile

## Overview
Build the multi-step creator profile editor and portfolio uploader. Follower counts are self-reported by creators.

---

## Manual Actions Required (You)

### 1. Configure Supabase Storage
- In your Supabase dashboard, go to **Storage**.
- Create a new bucket called `portfolio`.
- Set the bucket to **Public** (portfolio media must be publicly accessible for display on profile pages).
- Set a file size limit of **10MB** and restrict to allowed MIME types: `image/jpeg`, `image/png`, `image/webp`, `image/gif`, `video/mp4`.
- Create a second bucket called `avatars` (also public) for creator profile photos.

---

## Agent Instructions

### Step 1 — Multi-step form shell
Create `src/app/dashboard/creator/profile/page.tsx` as a client component.
Use local state to track the current step (1–5).
Steps: **Basic Info** → **Niche Tags** → **Social Accounts** → **Portfolio** → **Contact**.
Show a progress bar and step labels at the top.
Each step saves independently via a Server Action — do not require all steps to be completed before saving.

### Step 2 — Step 1: Basic Info
Fields:
- Profile photo (upload to `avatars` bucket in Supabase Storage)
- Display name (required)
- Username (required, unique, URL-safe: lowercase letters, numbers, hyphens only; validate uniqueness in real time via a debounced Server Action)
- Bio (textarea, max 500 characters)
- Country (searchable select from ISO country list)
- City (text input)
- Languages spoken (multi-select)

### Step 3 — Step 2: Niche Tags
Multi-select tag picker from a predefined list of content categories:
`Gaming`, `Beauty`, `Fashion`, `Finance`, `Fitness`, `Food`, `Travel`, `Tech`, `Parenting`, `Education`, `Music`, `Comedy`, `Lifestyle`, `Business`, `Pets`, `Sports`, `Health`, `Art`, `Other`.
Creators can select up to **5 tags**.
Store in `creator_profiles.content_types` as a text array.

### Step 4 — Step 3: Social Accounts
For each platform (YouTube, Instagram, TikTok, Twitch), show a collapsible section with:
- Username field (text)
- Profile URL field (URL validated)
- Follower count field (number input, positive integers only, no decimals)
Creators only fill in the platforms they are active on — all sections are optional.
Save/update each platform row via upsert into `social_accounts`.

### Step 5 — Profile completeness score
After every save, recompute the score server-side:
- Profile photo: +10 pts
- Display name: +10 pts
- Bio: +10 pts
- Country: +10 pts
- At least 1 niche tag: +15 pts
- At least 1 social account: +20 pts
- At least 1 portfolio item: +15 pts
- Contact info filled: +10 pts
**Total: 100 pts**

Store the result in `creator_profiles.profile_completeness_score`.
Display it as a progress bar in the dashboard header with label e.g. "Profile: 65% complete".

### Step 6 — Step 4: Portfolio
Drag-and-drop uploader (use `react-dropzone`).
On file drop:
1. Upload the file to Supabase Storage bucket `portfolio` under path `{creator_id}/{uuid}-{filename}`
2. On success: insert a row into `portfolio_items` with the public URL, type, and current order index
Support drag-to-reorder (use `@dnd-kit/core`). On reorder, update `order` for affected rows via a Server Action.
Allow deletion of individual portfolio items (deletes from both Storage and the table).

### Step 7 — Step 5: Contact
Fields:
- Contact email (separate from auth email)
- Booking URL (optional)
- Checkbox: **Show contact info publicly** — controls whether these fields are visible on the public profile

### Step 8 — Publish toggle
At the top of the profile dashboard, show a prominent toggle:
**Profile status: Draft | Published**
- Sets `creator_profiles.is_published`
- Show a warning if `profile_completeness_score < 50` when publishing: "Your profile is less than 50% complete. Consider filling in more details for better visibility."
- Unpublished profiles are invisible in search and return 404 at their public URL

---

## Verification

- [ ] All 5 steps save correctly to the database without losing data from other steps
- [ ] Username uniqueness validation fires on blur and shows an error for duplicates
- [ ] Profile photo uploads to the `avatars` bucket and displays in the editor
- [ ] Niche tag selection is capped at 5
- [ ] Social account follower count only accepts positive integers
- [ ] Completeness score updates after each save and shows the correct value
- [ ] Portfolio file uploads appear in Supabase Storage and are displayed in the editor
- [ ] Portfolio items can be reordered and deleted
- [ ] Publishing the profile makes it visible at `/creators/[username]`
- [ ] Setting the profile to Draft hides it from `/explore` and returns 404 at the public URL
