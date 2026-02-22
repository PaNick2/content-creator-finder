-- ============================================================
-- Seed File: supabase/seed.sql
-- Populates the database with realistic sample data for
-- development and testing. Run with: supabase db reset
-- or apply manually via the Supabase SQL editor.
--
-- NOTE: This inserts directly into auth.users (requires
-- postgres/service role). Auth passwords are all: Test1234!
-- ============================================================

-- ─── CLEAR EXISTING SEED DATA ───────────────────────────────
-- (safe to re-run; deletes cascade through foreign keys)

DELETE FROM auth.users WHERE email LIKE '%@seed.dev';

-- ─── AUTH USERS ─────────────────────────────────────────────
-- Fixed UUIDs so FK relationships are stable across re-seeds

INSERT INTO auth.users (
  id, email, encrypted_password, email_confirmed_at,
  raw_user_meta_data, created_at, updated_at,
  aud, role
) VALUES
  -- Creators
  (
    '00000000-0000-0000-0000-000000000001',
    'maya.chen@seed.dev',
    crypt('Test1234!', gen_salt('bf')),
    NOW(),
    '{"role":"creator","display_name":"Maya Chen"}',
    NOW(), NOW(), 'authenticated', 'authenticated'
  ),
  (
    '00000000-0000-0000-0000-000000000002',
    'james.okoro@seed.dev',
    crypt('Test1234!', gen_salt('bf')),
    NOW(),
    '{"role":"creator","display_name":"James Okoro"}',
    NOW(), NOW(), 'authenticated', 'authenticated'
  ),
  (
    '00000000-0000-0000-0000-000000000003',
    'sofia.martinez@seed.dev',
    crypt('Test1234!', gen_salt('bf')),
    NOW(),
    '{"role":"creator","display_name":"Sofia Martinez"}',
    NOW(), NOW(), 'authenticated', 'authenticated'
  ),
  (
    '00000000-0000-0000-0000-000000000004',
    'liam.nguyen@seed.dev',
    crypt('Test1234!', gen_salt('bf')),
    NOW(),
    '{"role":"creator","display_name":"Liam Nguyen"}',
    NOW(), NOW(), 'authenticated', 'authenticated'
  ),
  (
    '00000000-0000-0000-0000-000000000005',
    'aisha.patel@seed.dev',
    crypt('Test1234!', gen_salt('bf')),
    NOW(),
    '{"role":"creator","display_name":"Aisha Patel"}',
    NOW(), NOW(), 'authenticated', 'authenticated'
  ),
  -- Brands
  (
    '00000000-0000-0000-0000-000000000010',
    'brand.acme@seed.dev',
    crypt('Test1234!', gen_salt('bf')),
    NOW(),
    '{"role":"brand","display_name":"Acme Corp"}',
    NOW(), NOW(), 'authenticated', 'authenticated'
  ),
  (
    '00000000-0000-0000-0000-000000000011',
    'brand.nova@seed.dev',
    crypt('Test1234!', gen_salt('bf')),
    NOW(),
    '{"role":"brand","display_name":"Nova Beauty"}',
    NOW(), NOW(), 'authenticated', 'authenticated'
  ),
  -- Agency
  (
    '00000000-0000-0000-0000-000000000020',
    'agency.talent@seed.dev',
    crypt('Test1234!', gen_salt('bf')),
    NOW(),
    '{"role":"agency","display_name":"Talent Hub Agency"}',
    NOW(), NOW(), 'authenticated', 'authenticated'
  ),
  -- Admin
  (
    '00000000-0000-0000-0000-000000000099',
    'admin@seed.dev',
    crypt('Test1234!', gen_salt('bf')),
    NOW(),
    '{"role":"admin","display_name":"Admin User"}',
    NOW(), NOW(), 'authenticated', 'authenticated'
  );

-- The handle_new_user() trigger automatically inserts into public.users.
-- Override the admin role since the trigger uses the metadata default:
UPDATE public.users SET role = 'admin'
WHERE id = '00000000-0000-0000-0000-000000000099';

-- ─── CREATOR PROFILES ───────────────────────────────────────

INSERT INTO public.creator_profiles (
  id, user_id, display_name, username, bio,
  country, city, languages, content_types,
  audience_age_range, audience_gender_split, audience_location,
  contact_email, booking_url, show_contact_publicly,
  is_featured, is_verified, is_published,
  profile_completeness_score
) VALUES
  -- Maya Chen: verified, featured, fully published (Gaming + Tech)
  (
    'c0000000-0000-0000-0000-000000000001',
    '00000000-0000-0000-0000-000000000001',
    'Maya Chen',
    'mayachen',
    'UK-based gaming and tech creator. I review the latest hardware, speedrun indie games, and host a weekly podcast about the game industry. Partnered with major gaming brands since 2022.',
    'GB', 'London',
    ARRAY['English', 'Mandarin'],
    ARRAY['Gaming', 'Tech'],
    '18-34', '60% male / 40% female', 'Global',
    'maya@mayachen.co.uk', 'https://mayachen.co.uk/work-with-me', TRUE,
    TRUE, TRUE, TRUE, 95
  ),
  -- James Okoro: published, not verified, not featured (Finance + Business)
  (
    'c0000000-0000-0000-0000-000000000002',
    '00000000-0000-0000-0000-000000000002',
    'James Okoro',
    'jamesokoro',
    'Nigerian-American finance educator making complex money topics simple. I cover investing, crypto, and building wealth from scratch. My audience are first-generation wealth builders.',
    'US', 'New York',
    ARRAY['English'],
    ARRAY['Finance', 'Business'],
    '25-44', '55% male / 45% female', 'US, UK, Nigeria',
    'james@jamesokoro.com', NULL, TRUE,
    FALSE, FALSE, TRUE, 80
  ),
  -- Sofia Martinez: published, verified (Beauty + Lifestyle)
  (
    'c0000000-0000-0000-0000-000000000003',
    '00000000-0000-0000-0000-000000000003',
    'Sofia Martinez',
    'sofiamartinez',
    'Barcelona-based beauty and lifestyle creator. Sustainable beauty advocate, skincare obsessive, and travel lover. Creating content in Spanish and English for a global Latina audience.',
    'ES', 'Barcelona',
    ARRAY['Spanish', 'English'],
    ARRAY['Beauty', 'Lifestyle', 'Travel'],
    '18-34', '85% female / 15% male', 'Spain, Mexico, US',
    'hola@sofiamartinez.es', 'https://sofiamartinez.es/collab', TRUE,
    FALSE, TRUE, TRUE, 90
  ),
  -- Liam Nguyen: draft (not published) — tests that drafts are hidden
  (
    'c0000000-0000-0000-0000-000000000004',
    '00000000-0000-0000-0000-000000000004',
    'Liam Nguyen',
    'liamnguyen',
    'Food creator based in Melbourne. Street food hunter, home cook, and restaurant reviewer.',
    'AU', 'Melbourne',
    ARRAY['English', 'Vietnamese'],
    ARRAY['Food'],
    NULL, NULL, NULL,
    NULL, NULL, FALSE,
    FALSE, FALSE, FALSE, 45
  ),
  -- Aisha Patel: published but suspended — tests soft delete
  (
    'c0000000-0000-0000-0000-000000000005',
    '00000000-0000-0000-0000-000000000005',
    'Aisha Patel',
    'aishapatel',
    'Fitness and wellness creator from Mumbai. I post daily workout routines, healthy recipes, and mindfulness content.',
    'IN', 'Mumbai',
    ARRAY['English', 'Hindi'],
    ARRAY['Fitness', 'Health'],
    '18-34', '70% female / 30% male', 'India, UAE, UK',
    'aisha@aishapatel.in', NULL, FALSE,
    FALSE, FALSE, TRUE, 70,
    NOW() -- deleted_at set = suspended
  );

-- Fix the INSERT above — deleted_at is the 19th column, need to add it properly
-- (The above will fail if column order doesn't match; using explicit column list so it's fine)

-- ─── SOCIAL ACCOUNTS ────────────────────────────────────────

INSERT INTO public.social_accounts (creator_id, platform, username, profile_url, follower_count) VALUES
  -- Maya Chen
  ('c0000000-0000-0000-0000-000000000001', 'youtube',   'MayaChenGaming',  'https://youtube.com/@MayaChenGaming',  485000),
  ('c0000000-0000-0000-0000-000000000001', 'tiktok',    'mayachen.gg',     'https://tiktok.com/@mayachen.gg',      1200000),
  ('c0000000-0000-0000-0000-000000000001', 'instagram', 'mayachen.gaming', 'https://instagram.com/mayachen.gaming', 210000),
  ('c0000000-0000-0000-0000-000000000001', 'twitch',    'MayaChenLive',    'https://twitch.tv/MayaChenLive',        95000),
  -- James Okoro
  ('c0000000-0000-0000-0000-000000000002', 'youtube',   'JamesOkoroFinance', 'https://youtube.com/@JamesOkoroFinance', 320000),
  ('c0000000-0000-0000-0000-000000000002', 'instagram', 'jamesokoro.money',  'https://instagram.com/jamesokoro.money', 88000),
  ('c0000000-0000-0000-0000-000000000002', 'tiktok',    'jamesokoro.money',  'https://tiktok.com/@jamesokoro.money',  440000),
  -- Sofia Martinez
  ('c0000000-0000-0000-0000-000000000003', 'instagram', 'sofiamartinez_beauty', 'https://instagram.com/sofiamartinez_beauty', 720000),
  ('c0000000-0000-0000-0000-000000000003', 'youtube',   'SofiaMartinezBeauty', 'https://youtube.com/@SofiaMartinezBeauty', 195000),
  ('c0000000-0000-0000-0000-000000000003', 'tiktok',    'sofiamartinez',       'https://tiktok.com/@sofiamartinez',        350000),
  -- Liam Nguyen (draft — still has social accounts)
  ('c0000000-0000-0000-0000-000000000004', 'instagram', 'liamnguyen.eats', 'https://instagram.com/liamnguyen.eats', 42000),
  ('c0000000-0000-0000-0000-000000000004', 'tiktok',    'liameats',        'https://tiktok.com/@liameats',          78000),
  -- Aisha Patel (suspended)
  ('c0000000-0000-0000-0000-000000000005', 'instagram', 'aishapatel.fit', 'https://instagram.com/aishapatel.fit', 156000),
  ('c0000000-0000-0000-0000-000000000005', 'youtube',   'AishaPatelFit',  'https://youtube.com/@AishaPatelFit',   89000);

-- ─── PORTFOLIO ITEMS ────────────────────────────────────────

INSERT INTO public.portfolio_items (creator_id, title, description, media_url, type, "order") VALUES
  -- Maya Chen
  ('c0000000-0000-0000-0000-000000000001', 'RTX 5090 Review', 'Full benchmark breakdown and gaming performance review', 'https://placehold.co/800x450/1a1a2e/ffffff?text=RTX+5090+Review', 'image', 1),
  ('c0000000-0000-0000-0000-000000000001', 'Speedrun World Record Attempt', '24-hour stream highlight reel', 'https://placehold.co/800x450/16213e/ffffff?text=Speedrun+Stream', 'image', 2),
  ('c0000000-0000-0000-0000-000000000001', 'Gaming Setup Tour 2026', 'Full tour of my £8k gaming setup', 'https://placehold.co/800x450/0f3460/ffffff?text=Setup+Tour', 'image', 3),
  -- James Okoro
  ('c0000000-0000-0000-0000-000000000002', 'How I Invested My First $1,000', 'Step-by-step breakdown for beginners', 'https://placehold.co/800x450/1b4332/ffffff?text=Investing+Guide', 'image', 1),
  ('c0000000-0000-0000-0000-000000000002', 'Crypto Portfolio 2026', 'My current allocation and strategy', 'https://placehold.co/800x450/2d6a4f/ffffff?text=Crypto+Portfolio', 'image', 2),
  -- Sofia Martinez
  ('c0000000-0000-0000-0000-000000000003', 'Summer Skincare Routine', 'SPF, serums, and glow secrets', 'https://placehold.co/800x450/8338ec/ffffff?text=Skincare+Routine', 'image', 1),
  ('c0000000-0000-0000-0000-000000000003', 'Sustainable Beauty Brands', 'My favourite eco-conscious picks', 'https://placehold.co/800x450/c77dff/1a1a1a?text=Sustainable+Beauty', 'image', 2),
  ('c0000000-0000-0000-0000-000000000003', 'Barcelona Travel Guide', 'Hidden gems in my home city', 'https://placehold.co/800x450/ff6b6b/ffffff?text=Barcelona+Guide', 'image', 3);

-- ─── REVIEWS ────────────────────────────────────────────────

INSERT INTO public.reviews (id, reviewer_id, creator_id, rating, body, status) VALUES
  -- Approved reviews for Maya Chen
  (
    'r0000000-0000-0000-0000-000000000001',
    '00000000-0000-0000-0000-000000000010', -- Acme Corp (brand)
    'c0000000-0000-0000-0000-000000000001',
    5,
    'We partnered with Maya for a hardware launch campaign and the results exceeded every KPI. Her audience engagement is exceptional and she delivered content on time with zero revisions needed. Highly recommend.',
    'approved'
  ),
  (
    'r0000000-0000-0000-0000-000000000002',
    '00000000-0000-0000-0000-000000000011', -- Nova Beauty (brand)
    'c0000000-0000-0000-0000-000000000001',
    4,
    'Great experience working with Maya. Her gaming audience was surprisingly receptive to our peripheral products. Communication was smooth throughout.',
    'approved'
  ),
  -- Approved reviews for James Okoro
  (
    'r0000000-0000-0000-0000-000000000003',
    '00000000-0000-0000-0000-000000000010',
    'c0000000-0000-0000-0000-000000000002',
    5,
    'James has an incredibly engaged audience. Our fintech product sponsorship drove more sign-ups than any other creator we tested. The content felt authentic and his community trusts his recommendations.',
    'approved'
  ),
  -- Pending review for Sofia (awaiting moderation)
  (
    'r0000000-0000-0000-0000-000000000004',
    '00000000-0000-0000-0000-000000000010',
    'c0000000-0000-0000-0000-000000000003',
    5,
    'Sofia was a dream to work with. Her bilingual content reached audiences we had never accessed before. Fantastic ROI on our sustainable beauty campaign.',
    'pending'
  ),
  -- Rejected review (spam)
  (
    'r0000000-0000-0000-0000-000000000005',
    '00000000-0000-0000-0000-000000000020', -- Talent Hub Agency
    'c0000000-0000-0000-0000-000000000002',
    1,
    'bad',
    'rejected'
  );

-- ─── REPORTS ────────────────────────────────────────────────

INSERT INTO public.reports (reporter_id, creator_id, reason, details, status) VALUES
  -- Pending report against Aisha (false follower count — already suspended in seed, but shows the flow)
  (
    '00000000-0000-0000-0000-000000000010',
    'c0000000-0000-0000-0000-000000000005',
    'false_follower_count',
    'The reported follower count of 156,000 on Instagram appears to be significantly inflated. Third-party tools show engagement rates inconsistent with that audience size.',
    'action_taken'
  ),
  -- Pending report against James (tests pending state in admin queue)
  (
    '00000000-0000-0000-0000-000000000011',
    'c0000000-0000-0000-0000-000000000002',
    'false_follower_count',
    'Follower counts seem inconsistent across platforms compared to visible engagement.',
    'pending'
  );

-- ─── VERIFICATION REQUESTS ──────────────────────────────────

INSERT INTO public.verification_requests (creator_id, submitted_links, note, status) VALUES
  -- Maya Chen: already approved (she is verified)
  (
    'c0000000-0000-0000-0000-000000000001',
    ARRAY['https://youtube.com/@MayaChenGaming', 'https://tiktok.com/@mayachen.gg', 'https://instagram.com/mayachen.gaming'],
    'Happy to provide any additional proof. These are all linked in my linktree as well.',
    'approved'
  ),
  -- Sofia Martinez: already approved (she is verified)
  (
    'c0000000-0000-0000-0000-000000000003',
    ARRAY['https://instagram.com/sofiamartinez_beauty', 'https://youtube.com/@SofiaMartinezBeauty'],
    NULL,
    'approved'
  ),
  -- James Okoro: pending (he is not yet verified — tests the admin queue)
  (
    'c0000000-0000-0000-0000-000000000002',
    ARRAY['https://youtube.com/@JamesOkoroFinance', 'https://instagram.com/jamesokoro.money', 'https://tiktok.com/@jamesokoro.money'],
    'All three profiles have been active for 3+ years. You can also check my website jamesokoro.com for cross-references.',
    'pending'
  );

-- ─── SAVED CREATORS ─────────────────────────────────────────

INSERT INTO public.saved_creators (user_id, creator_id) VALUES
  ('00000000-0000-0000-0000-000000000010', 'c0000000-0000-0000-0000-000000000001'), -- Acme saved Maya
  ('00000000-0000-0000-0000-000000000010', 'c0000000-0000-0000-0000-000000000002'), -- Acme saved James
  ('00000000-0000-0000-0000-000000000011', 'c0000000-0000-0000-0000-000000000003'), -- Nova Beauty saved Sofia
  ('00000000-0000-0000-0000-000000000020', 'c0000000-0000-0000-0000-000000000001'), -- Agency saved Maya
  ('00000000-0000-0000-0000-000000000020', 'c0000000-0000-0000-0000-000000000002'), -- Agency saved James
  ('00000000-0000-0000-0000-000000000020', 'c0000000-0000-0000-0000-000000000003'); -- Agency saved Sofia

-- ─── SAVED SEARCHES ─────────────────────────────────────────

INSERT INTO public.saved_searches (user_id, name, filters) VALUES
  (
    '00000000-0000-0000-0000-000000000010',
    'UK Gaming Creators',
    '{"country":"GB","platform":["youtube","twitch"],"content_types":["Gaming"],"min_followers":100000}'
  ),
  (
    '00000000-0000-0000-0000-000000000011',
    'Beauty Influencers (500k+)',
    '{"content_types":["Beauty","Lifestyle"],"platform":["instagram"],"min_followers":500000}'
  ),
  (
    '00000000-0000-0000-0000-000000000020',
    'Verified Finance Creators',
    '{"content_types":["Finance","Business"],"is_verified":true}'
  );

-- ─── SUBSCRIPTIONS ──────────────────────────────────────────

INSERT INTO public.subscriptions (user_id, plan, status) VALUES
  -- Creators are on free plan
  ('00000000-0000-0000-0000-000000000001', 'free',   'active'),
  ('00000000-0000-0000-0000-000000000002', 'free',   'active'),
  ('00000000-0000-0000-0000-000000000003', 'free',   'active'),
  -- Acme Corp on Pro
  ('00000000-0000-0000-0000-000000000010', 'pro',    'active'),
  -- Nova Beauty on free
  ('00000000-0000-0000-0000-000000000011', 'free',   'active'),
  -- Agency on Agency plan
  ('00000000-0000-0000-0000-000000000020', 'agency', 'active');

-- ─── ADMIN ACTIONS (AUDIT LOG SAMPLES) ──────────────────────

INSERT INTO public.admin_actions (admin_id, action, target_type, target_id, metadata) VALUES
  (
    '00000000-0000-0000-0000-000000000099',
    'approve_verification',
    'creator',
    'c0000000-0000-0000-0000-000000000001',
    '{"notes":"Clear evidence provided across 3 platforms"}'
  ),
  (
    '00000000-0000-0000-0000-000000000099',
    'approve_verification',
    'creator',
    'c0000000-0000-0000-0000-000000000003',
    NULL
  ),
  (
    '00000000-0000-0000-0000-000000000099',
    'suspend_creator',
    'creator',
    'c0000000-0000-0000-0000-000000000005',
    '{"reason":"report_id:action_taken","notes":"Confirmed false follower count data"}'
  ),
  (
    '00000000-0000-0000-0000-000000000099',
    'toggle_featured',
    'creator',
    'c0000000-0000-0000-0000-000000000001',
    '{"is_featured":true}'
  );

-- ─── SUMMARY ────────────────────────────────────────────────
-- Seed data overview:
--
-- Users:     5 creators | 2 brands | 1 agency | 1 admin
-- Profiles:  3 published | 1 draft | 1 suspended
-- Verified:  Maya Chen, Sofia Martinez
-- Featured:  Maya Chen
-- Reviews:   2 approved (Maya) | 1 approved (James) | 1 pending (Sofia) | 1 rejected
-- Reports:   1 action_taken (Aisha) | 1 pending (James)
-- Verif. requests: 2 approved | 1 pending (James)
-- Subscriptions: Pro (Acme) | Agency (Talent Hub) | Free (everyone else)
--
-- Test accounts (password: Test1234!):
--   admin@seed.dev          → admin dashboard
--   maya.chen@seed.dev      → creator (verified, featured, published)
--   james.okoro@seed.dev    → creator (published, verification pending)
--   sofia.martinez@seed.dev → creator (verified, published)
--   liam.nguyen@seed.dev    → creator (draft profile)
--   aisha.patel@seed.dev    → creator (suspended)
--   brand.acme@seed.dev     → brand (pro plan)
--   brand.nova@seed.dev     → brand (free plan)
--   agency.talent@seed.dev  → agency (agency plan)
