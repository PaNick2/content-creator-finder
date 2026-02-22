-- ============================================================
-- Migration: 001_initial_schema
-- Creates all tables, enums, indexes, and RLS policies
-- ============================================================

-- ─── ENUMS ──────────────────────────────────────────────────

CREATE TYPE user_role AS ENUM ('creator', 'brand', 'agency', 'admin');
CREATE TYPE platform_type AS ENUM ('youtube', 'instagram', 'tiktok', 'twitch');
CREATE TYPE review_status AS ENUM ('pending', 'approved', 'rejected');
CREATE TYPE report_reason AS ENUM (
  'false_follower_count',
  'fake_profile',
  'inappropriate_content',
  'spam',
  'impersonation',
  'other'
);
CREATE TYPE report_status AS ENUM ('pending', 'reviewed', 'dismissed', 'action_taken');
CREATE TYPE verification_status AS ENUM ('pending', 'approved', 'rejected');
CREATE TYPE subscription_plan AS ENUM ('free', 'pro', 'agency');
CREATE TYPE portfolio_item_type AS ENUM ('image', 'video', 'link');

-- ─── USERS (extends auth.users) ─────────────────────────────

CREATE TABLE public.users (
  id          UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role        user_role NOT NULL DEFAULT 'creator',
  display_name TEXT,
  avatar_url  TEXT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own profile"
  ON public.users FOR SELECT
  USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile"
  ON public.users FOR UPDATE
  USING (auth.uid() = id);

CREATE POLICY "Users can insert their own profile"
  ON public.users FOR INSERT
  WITH CHECK (auth.uid() = id);

-- Allow admins to read all users
CREATE POLICY "Admins can view all users"
  ON public.users FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

-- ─── CREATOR PROFILES ───────────────────────────────────────

CREATE TABLE public.creator_profiles (
  id                        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                   UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  display_name              TEXT,
  username                  TEXT UNIQUE,
  bio                       TEXT,
  country                   TEXT,
  city                      TEXT,
  languages                 TEXT[],
  content_types             TEXT[],
  audience_age_range        TEXT,
  audience_gender_split     TEXT,
  audience_location         TEXT,
  contact_email             TEXT,
  booking_url               TEXT,
  show_contact_publicly     BOOLEAN NOT NULL DEFAULT FALSE,
  is_featured               BOOLEAN NOT NULL DEFAULT FALSE,
  is_verified               BOOLEAN NOT NULL DEFAULT FALSE,
  is_published              BOOLEAN NOT NULL DEFAULT FALSE,
  profile_completeness_score INTEGER NOT NULL DEFAULT 0,
  deleted_at                TIMESTAMPTZ DEFAULT NULL,
  created_at                TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at                TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.creator_profiles ENABLE ROW LEVEL SECURITY;

-- Public can view published, non-deleted profiles
CREATE POLICY "Public can view published creator profiles"
  ON public.creator_profiles FOR SELECT
  USING (is_published = TRUE AND deleted_at IS NULL);

-- Owners can view their own profile regardless of published state
CREATE POLICY "Owners can view their own creator profile"
  ON public.creator_profiles FOR SELECT
  USING (user_id = auth.uid());

-- Owners can update their own profile
CREATE POLICY "Owners can update their own creator profile"
  ON public.creator_profiles FOR UPDATE
  USING (user_id = auth.uid());

-- Owners can insert their own profile
CREATE POLICY "Owners can insert their own creator profile"
  ON public.creator_profiles FOR INSERT
  WITH CHECK (user_id = auth.uid());

-- Admins can do everything
CREATE POLICY "Admins have full access to creator profiles"
  ON public.creator_profiles FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

-- Indexes for search filters
CREATE INDEX idx_creator_profiles_country ON public.creator_profiles(country);
CREATE INDEX idx_creator_profiles_is_published ON public.creator_profiles(is_published);
CREATE INDEX idx_creator_profiles_is_featured ON public.creator_profiles(is_featured);
CREATE INDEX idx_creator_profiles_is_verified ON public.creator_profiles(is_verified);
CREATE INDEX idx_creator_profiles_completeness ON public.creator_profiles(profile_completeness_score);
CREATE INDEX idx_creator_profiles_deleted_at ON public.creator_profiles(deleted_at);
CREATE INDEX idx_creator_profiles_username ON public.creator_profiles(username);
CREATE INDEX idx_creator_profiles_content_types ON public.creator_profiles USING GIN(content_types);

-- Auto-update updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER set_creator_profiles_updated_at
  BEFORE UPDATE ON public.creator_profiles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ─── SOCIAL ACCOUNTS ────────────────────────────────────────

CREATE TABLE public.social_accounts (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  creator_id     UUID NOT NULL REFERENCES public.creator_profiles(id) ON DELETE CASCADE,
  platform       platform_type NOT NULL,
  username       TEXT,
  profile_url    TEXT,
  follower_count BIGINT CHECK (follower_count >= 0),
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (creator_id, platform)
);

ALTER TABLE public.social_accounts ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public can view social accounts of published creators"
  ON public.social_accounts FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.creator_profiles
      WHERE id = creator_id AND is_published = TRUE AND deleted_at IS NULL
    )
  );

CREATE POLICY "Owners can manage their social accounts"
  ON public.social_accounts FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.creator_profiles
      WHERE id = creator_id AND user_id = auth.uid()
    )
  );

CREATE INDEX idx_social_accounts_creator_id ON public.social_accounts(creator_id);
CREATE INDEX idx_social_accounts_platform ON public.social_accounts(platform);
CREATE INDEX idx_social_accounts_follower_count ON public.social_accounts(follower_count);

-- ─── PORTFOLIO ITEMS ────────────────────────────────────────

CREATE TABLE public.portfolio_items (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  creator_id  UUID NOT NULL REFERENCES public.creator_profiles(id) ON DELETE CASCADE,
  title       TEXT,
  description TEXT,
  media_url   TEXT NOT NULL,
  type        portfolio_item_type NOT NULL,
  "order"     INTEGER NOT NULL DEFAULT 0,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.portfolio_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public can view portfolio items of published creators"
  ON public.portfolio_items FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.creator_profiles
      WHERE id = creator_id AND is_published = TRUE AND deleted_at IS NULL
    )
  );

CREATE POLICY "Owners can manage their portfolio items"
  ON public.portfolio_items FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.creator_profiles
      WHERE id = creator_id AND user_id = auth.uid()
    )
  );

CREATE INDEX idx_portfolio_items_creator_id ON public.portfolio_items(creator_id);

-- ─── REVIEWS ────────────────────────────────────────────────

CREATE TABLE public.reviews (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reviewer_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  creator_id  UUID NOT NULL REFERENCES public.creator_profiles(id) ON DELETE CASCADE,
  rating      SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
  body        TEXT NOT NULL,
  status      review_status NOT NULL DEFAULT 'pending',
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (reviewer_id, creator_id)
);

ALTER TABLE public.reviews ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public can view approved reviews"
  ON public.reviews FOR SELECT
  USING (status = 'approved');

CREATE POLICY "Reviewers can view their own reviews"
  ON public.reviews FOR SELECT
  USING (reviewer_id = auth.uid());

CREATE POLICY "Authenticated users can insert reviews"
  ON public.reviews FOR INSERT
  WITH CHECK (auth.uid() = reviewer_id);

CREATE POLICY "Admins can manage all reviews"
  ON public.reviews FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

CREATE INDEX idx_reviews_creator_id ON public.reviews(creator_id);
CREATE INDEX idx_reviews_status ON public.reviews(status);

-- Rating summary view
CREATE VIEW public.creator_rating_summary AS
SELECT
  creator_id,
  ROUND(AVG(rating)::numeric, 1) AS avg_rating,
  COUNT(*) AS review_count
FROM public.reviews
WHERE status = 'approved'
GROUP BY creator_id;

-- ─── REPORTS ────────────────────────────────────────────────

CREATE TABLE public.reports (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  creator_id  UUID NOT NULL REFERENCES public.creator_profiles(id) ON DELETE CASCADE,
  reason      report_reason NOT NULL,
  details     TEXT,
  status      report_status NOT NULL DEFAULT 'pending',
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  reviewed_by UUID REFERENCES public.users(id) ON DELETE SET NULL,
  reviewed_at TIMESTAMPTZ
);

-- Partial unique index: one open report per reporter+creator
CREATE UNIQUE INDEX idx_reports_unique_pending
  ON public.reports (reporter_id, creator_id)
  WHERE status = 'pending';

ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can insert reports"
  ON public.reports FOR INSERT
  WITH CHECK (auth.uid() = reporter_id);

CREATE POLICY "Reporters can view their own reports"
  ON public.reports FOR SELECT
  USING (reporter_id = auth.uid());

CREATE POLICY "Admins can manage all reports"
  ON public.reports FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

CREATE INDEX idx_reports_creator_id ON public.reports(creator_id);
CREATE INDEX idx_reports_status ON public.reports(status);

-- ─── VERIFICATION REQUESTS ──────────────────────────────────

CREATE TABLE public.verification_requests (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  creator_id      UUID NOT NULL REFERENCES public.creator_profiles(id) ON DELETE CASCADE,
  submitted_links TEXT[] NOT NULL,
  note            TEXT,
  status          verification_status NOT NULL DEFAULT 'pending',
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  reviewed_by     UUID REFERENCES public.users(id) ON DELETE SET NULL,
  reviewed_at     TIMESTAMPTZ
);

ALTER TABLE public.verification_requests ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Creators can view their own verification requests"
  ON public.verification_requests FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.creator_profiles
      WHERE id = creator_id AND user_id = auth.uid()
    )
  );

CREATE POLICY "Creators can insert their own verification requests"
  ON public.verification_requests FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.creator_profiles
      WHERE id = creator_id AND user_id = auth.uid()
    )
  );

CREATE POLICY "Admins can manage all verification requests"
  ON public.verification_requests FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

CREATE INDEX idx_verification_requests_creator_id ON public.verification_requests(creator_id);
CREATE INDEX idx_verification_requests_status ON public.verification_requests(status);

-- ─── SAVED CREATORS ─────────────────────────────────────────

CREATE TABLE public.saved_creators (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  creator_id UUID NOT NULL REFERENCES public.creator_profiles(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, creator_id)
);

ALTER TABLE public.saved_creators ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage their own saved creators"
  ON public.saved_creators FOR ALL
  USING (user_id = auth.uid());

CREATE INDEX idx_saved_creators_user_id ON public.saved_creators(user_id);

-- ─── SAVED SEARCHES ─────────────────────────────────────────

CREATE TABLE public.saved_searches (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  name       TEXT NOT NULL,
  filters    JSONB NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.saved_searches ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can manage their own saved searches"
  ON public.saved_searches FOR ALL
  USING (user_id = auth.uid());

CREATE INDEX idx_saved_searches_user_id ON public.saved_searches(user_id);

-- ─── SUBSCRIPTIONS ──────────────────────────────────────────

CREATE TABLE public.subscriptions (
  id                     UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  plan                   subscription_plan NOT NULL DEFAULT 'free',
  stripe_customer_id     TEXT,
  stripe_subscription_id TEXT,
  status                 TEXT NOT NULL DEFAULT 'active',
  expires_at             TIMESTAMPTZ,
  created_at             TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at             TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id)
);

ALTER TABLE public.subscriptions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own subscription"
  ON public.subscriptions FOR SELECT
  USING (user_id = auth.uid());

-- Only service role can insert/update (done via webhook)
CREATE POLICY "Admins can view all subscriptions"
  ON public.subscriptions FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

CREATE TRIGGER set_subscriptions_updated_at
  BEFORE UPDATE ON public.subscriptions
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE INDEX idx_subscriptions_user_id ON public.subscriptions(user_id);
CREATE INDEX idx_subscriptions_stripe_customer_id ON public.subscriptions(stripe_customer_id);

-- ─── ADMIN ACTIONS (AUDIT LOG) ──────────────────────────────

CREATE TABLE public.admin_actions (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  admin_id    UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  action      TEXT NOT NULL,
  target_type TEXT NOT NULL,
  target_id   TEXT NOT NULL,
  metadata    JSONB,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.admin_actions ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Admins can manage audit log"
  ON public.admin_actions FOR ALL
  USING (
    EXISTS (
      SELECT 1 FROM public.users
      WHERE id = auth.uid() AND role = 'admin'
    )
  );

CREATE INDEX idx_admin_actions_admin_id ON public.admin_actions(admin_id);
CREATE INDEX idx_admin_actions_created_at ON public.admin_actions(created_at DESC);

-- ─── AUTO-CREATE USER PROFILE ON SIGNUP ─────────────────────
-- Trigger to insert a row into public.users when a new auth user is created

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (id, role, display_name, avatar_url)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'role', 'creator')::user_role,
    NEW.raw_user_meta_data->>'display_name',
    NEW.raw_user_meta_data->>'avatar_url'
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
