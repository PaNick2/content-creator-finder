# Phase 2 — Auth & Roles

## Overview
Implement authentication (email/password + Google OAuth) and role-based access control for Creator, Brand, Agency, and Admin users.

---

## Manual Actions Required (You)

### 1. Enable Google OAuth in Supabase
- In your Supabase dashboard, go to **Authentication → Providers**.
- Enable **Google**.
- You will need a Google OAuth Client ID and Secret:
  - Go to https://console.cloud.google.com
  - Create a new project (or use an existing one).
  - Go to **APIs & Services → Credentials → Create Credentials → OAuth Client ID**.
  - Set application type to **Web application**.
  - Add authorised redirect URI: `https://YOUR_PROJECT_REF.supabase.co/auth/v1/callback`
  - Also add `http://localhost:3000/auth/callback` for local development.
  - Copy the **Client ID** and **Client Secret** into Supabase.

### 2. Set Auth Redirect URLs in Supabase
- In **Authentication → URL Configuration**:
  - **Site URL**: your production URL (e.g. `https://yoursite.com`)
  - **Redirect URLs**: add `http://localhost:3000/**` and your production URL pattern (e.g. `https://yoursite.com/**`)

---

## Agent Instructions

### Step 1 — Sign-up page (`/sign-up`)
Create `src/app/sign-up/page.tsx`:
- Role selection at the top: **Creator**, **Brand**, **Agency** (rendered as clickable cards)
- Email and password fields
- On submit: call Supabase `auth.signUp()`, then insert a row into the `users` profile table with the chosen role
- After sign-up, show a message: "Check your email to confirm your account"
- Link to `/sign-in` at the bottom

### Step 2 — Sign-in page (`/sign-in`)
Create `src/app/sign-in/page.tsx`:
- Email and password form
- **Continue with Google** button (calls `supabase.auth.signInWithOAuth({ provider: 'google' })`)
- On successful sign-in, redirect based on role (see Step 4)
- Link to `/sign-up` at the bottom

### Step 3 — Auth callback route
Create `src/app/auth/callback/route.ts`:
- Handles the OAuth code exchange for Google sign-in
- Exchanges the `code` param for a session using `supabase.auth.exchangeCodeForSession()`
- Reads the user's role and redirects to the correct dashboard (see Step 4)

### Step 4 — Role-based redirects
After successful sign-in or OAuth callback, read the user's role from the `users` table and redirect:
- `creator` → `/dashboard/creator`
- `brand` → `/dashboard/brand`
- `agency` → `/dashboard/brand`
- `admin` → `/admin`
- New Google OAuth users with no role yet → `/sign-up?step=role` to complete role selection

### Step 5 — Protect routes in `middleware.ts`
Extend the existing middleware to check the user's role for protected routes:
- `/dashboard/creator/*` — requires `creator` role
- `/dashboard/brand/*` — requires `brand` or `agency` role
- `/admin/*` — requires `admin` role
- Any authenticated route accessed without a session → redirect to `/sign-in`
- Include the original URL as a `redirectTo` param so the user lands back after sign-in

### Step 6 — `useSession()` hook
Create `src/hooks/useSession.ts`:
- A client-side hook that returns `{ user, role, loading }` using Supabase's `onAuthStateChange`
- Used throughout the app to conditionally render UI (e.g. show "Report" button only to logged-in users)

### Step 7 — Sign-out
Create a `signOut` Server Action in `src/actions/auth.ts`:
- Calls `supabase.auth.signOut()`
- Redirects to `/`
Add a sign-out button in the shared navigation component that calls this action.

---

## Verification

- [ ] Can sign up as Creator — redirected to `/dashboard/creator`
- [ ] Can sign up as Brand — redirected to `/dashboard/brand`
- [ ] Can sign up as Agency — redirected to `/dashboard/brand`
- [ ] Google OAuth sign-in completes and redirects to the correct dashboard
- [ ] Visiting `/dashboard/creator` while signed out redirects to `/sign-in`
- [ ] Visiting `/admin` as a non-admin redirects away
- [ ] Sign-out clears the session and redirects to `/`
- [ ] `users` table in Supabase has the correct `role` for each test account
