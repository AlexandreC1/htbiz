BEGIN;

CREATE TABLE IF NOT EXISTS public.reports (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id     UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  target_type     TEXT NOT NULL,
  target_id       UUID NOT NULL,
  reason          TEXT NOT NULL,
  note            TEXT,
  status          TEXT NOT NULL DEFAULT 'open',
  resolved_by     UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  resolved_at     TIMESTAMPTZ,
  resolution_note TEXT,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT reports_one_per_reporter UNIQUE (reporter_id, target_type, target_id),
  CONSTRAINT reports_target_type_valid
    CHECK (target_type IN ('review', 'business', 'business_image', 'user')),
  CONSTRAINT reports_reason_valid
    CHECK (reason IN ('spam', 'fake_review', 'offensive', 'wrong_information',
                      'not_a_real_business', 'privacy', 'harassment')),
  CONSTRAINT reports_note_len CHECK (note IS NULL OR char_length(note) <= 500),
  CONSTRAINT reports_status_valid CHECK (status IN ('open', 'actioned', 'dismissed')),
  CONSTRAINT reports_resolution_note_len
    CHECK (resolution_note IS NULL OR char_length(resolution_note) <= 500)
);

CREATE INDEX IF NOT EXISTS idx_reports_target
  ON public.reports (target_type, target_id, status);
CREATE INDEX IF NOT EXISTS idx_reports_status_created
  ON public.reports (status, created_at);
CREATE INDEX IF NOT EXISTS idx_reports_resolved_by
  ON public.reports (resolved_by);

CREATE TABLE IF NOT EXISTS public.user_blocks (
  blocker_id   UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  blocked_id   UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  blocked_name TEXT NOT NULL,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (blocker_id, blocked_id),
  CONSTRAINT user_blocks_not_self CHECK (blocker_id <> blocked_id),
  CONSTRAINT user_blocks_name_len CHECK (char_length(blocked_name) <= 120)
);

CREATE INDEX IF NOT EXISTS idx_user_blocks_blocked
  ON public.user_blocks (blocked_id);

CREATE TABLE IF NOT EXISTS public.moderation_actions (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  admin_id    UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  action      TEXT NOT NULL,
  target_type TEXT NOT NULL,
  target_id   UUID NOT NULL,
  report_id   UUID REFERENCES public.reports(id) ON DELETE SET NULL,
  note        TEXT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT moderation_actions_action_valid
    CHECK (action IN ('dismiss_report', 'hide_review', 'restore_review',
                      'hide_image', 'restore_image', 'suspend_business',
                      'restore_business', 'ban_user', 'unban_user',
                      'verify_business', 'reject_business', 'auto_hide')),
  CONSTRAINT moderation_actions_target_type_valid
    CHECK (target_type IN ('review', 'business', 'business_image', 'user')),
  CONSTRAINT moderation_actions_note_len CHECK (note IS NULL OR char_length(note) <= 500)
);

CREATE INDEX IF NOT EXISTS idx_moderation_actions_created
  ON public.moderation_actions (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_moderation_actions_target
  ON public.moderation_actions (target_type, target_id);
CREATE INDEX IF NOT EXISTS idx_moderation_actions_admin
  ON public.moderation_actions (admin_id);
CREATE INDEX IF NOT EXISTS idx_moderation_actions_report
  ON public.moderation_actions (report_id);

ALTER TABLE public.reviews         ADD COLUMN IF NOT EXISTS hidden_at    TIMESTAMPTZ;
ALTER TABLE public.business_images ADD COLUMN IF NOT EXISTS hidden_at    TIMESTAMPTZ;
ALTER TABLE public.businesses      ADD COLUMN IF NOT EXISTS suspended_at TIMESTAMPTZ;
ALTER TABLE public.profiles        ADD COLUMN IF NOT EXISTS banned_until TIMESTAMPTZ;


ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_blocks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.moderation_actions ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.reports FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.reports TO authenticated;
GRANT ALL ON public.reports TO service_role;

REVOKE ALL ON public.user_blocks FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.user_blocks TO anon, authenticated;
GRANT ALL ON public.user_blocks TO service_role;

REVOKE ALL ON public.moderation_actions FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.moderation_actions TO authenticated;
GRANT ALL ON public.moderation_actions TO service_role;

DROP POLICY IF EXISTS "reports_select_own_or_admin" ON public.reports;
CREATE POLICY "reports_select_own_or_admin"
  ON public.reports FOR SELECT
  TO authenticated
  USING (auth.uid() = reporter_id OR public.htbiz_is_admin());

DROP POLICY IF EXISTS "user_blocks_select_own" ON public.user_blocks;
CREATE POLICY "user_blocks_select_own"
  ON public.user_blocks FOR SELECT
  USING (auth.uid() = blocker_id);

DROP POLICY IF EXISTS "moderation_actions_select_admin" ON public.moderation_actions;
CREATE POLICY "moderation_actions_select_admin"
  ON public.moderation_actions FOR SELECT
  TO authenticated
  USING (public.htbiz_is_admin());

CREATE OR REPLACE FUNCTION public.moderation_actions_append_only()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public, pg_catalog
AS $fn$
BEGIN
  IF NOT public.htbiz_is_privileged() THEN
    RAISE EXCEPTION 'The moderation log cannot be changed'
      USING ERRCODE = '42501';
  END IF;

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$fn$;

DROP TRIGGER IF EXISTS trg_moderation_actions_append_only ON public.moderation_actions;
CREATE TRIGGER trg_moderation_actions_append_only
  BEFORE UPDATE OR DELETE ON public.moderation_actions
  FOR EACH ROW EXECUTE FUNCTION public.moderation_actions_append_only();


CREATE OR REPLACE FUNCTION public.businesses_guard_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public, pg_catalog
AS $fn$
BEGIN
  IF public.htbiz_is_privileged() THEN
    RETURN NEW;
  END IF;

  NEW.owner_id                 := OLD.owner_id;
  NEW.created_at               := OLD.created_at;
  NEW.rating                   := OLD.rating;
  NEW.total_reviews            := OLD.total_reviews;
  NEW.verification_reviewed_at := OLD.verification_reviewed_at;
  NEW.verification_note        := OLD.verification_note;
  NEW.deleted_at               := OLD.deleted_at;
  NEW.suspended_at             := OLD.suspended_at;

  IF NEW.verification_status IS DISTINCT FROM OLD.verification_status THEN
    IF NEW.verification_status = 'pending'
       AND coalesce(OLD.verification_status, 'none') IN ('none', 'rejected') THEN
      NEW.verification_submitted_at := now();
    ELSE
      NEW.verification_status       := OLD.verification_status;
      NEW.verification_submitted_at := OLD.verification_submitted_at;
    END IF;
  ELSE
    NEW.verification_submitted_at := OLD.verification_submitted_at;
  END IF;

  IF NEW.patent_doc_url IS DISTINCT FROM OLD.patent_doc_url
     AND OLD.verification_status = 'verified' THEN
    NEW.verification_status       := 'pending';
    NEW.verification_submitted_at := now();
  END IF;

  RETURN NEW;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.reviews_guard_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public, pg_catalog
AS $fn$
DECLARE
  biz_owner UUID;
BEGIN
  IF public.htbiz_is_privileged() THEN
    RETURN NEW;
  END IF;

  NEW.id          := OLD.id;
  NEW.user_id     := OLD.user_id;
  NEW.business_id := OLD.business_id;
  NEW.created_at  := OLD.created_at;
  NEW.user_email  := OLD.user_email;
  NEW.hidden_at   := OLD.hidden_at;

  SELECT owner_id INTO biz_owner FROM public.businesses WHERE id = OLD.business_id;

  IF auth.uid() = OLD.user_id THEN
    NEW.owner_reply       := OLD.owner_reply;
    NEW.owner_reply_at    := OLD.owner_reply_at;
    NEW.is_verified_visit := OLD.is_verified_visit;
    NEW.user_name         := OLD.user_name;

  ELSIF auth.uid() = biz_owner THEN
    NEW.rating            := OLD.rating;
    NEW.comment           := OLD.comment;
    NEW.image_urls        := OLD.image_urls;
    NEW.image_url         := OLD.image_url;
    NEW.is_verified_visit := OLD.is_verified_visit;
    NEW.user_name         := OLD.user_name;

    IF NEW.owner_reply IS DISTINCT FROM OLD.owner_reply THEN
      NEW.owner_reply_at := CASE WHEN NEW.owner_reply IS NULL THEN NULL ELSE now() END;
    END IF;

  ELSE
    RAISE EXCEPTION 'Not permitted to modify this review'
      USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.profiles_guard_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public, pg_catalog
AS $fn$
BEGIN
  IF public.htbiz_is_privileged() THEN
    RETURN NEW;
  END IF;

  NEW.id           := OLD.id;
  NEW.created_at   := OLD.created_at;
  NEW.banned_until := OLD.banned_until;

  IF NEW.role IS DISTINCT FROM OLD.role
     AND NEW.role NOT IN ('client', 'business_owner') THEN
    NEW.role := OLD.role;
  END IF;

  RETURN NEW;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.business_images_guard_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public, pg_catalog
AS $fn$
BEGIN
  IF public.htbiz_is_privileged() THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    NEW.hidden_at := NULL;
  ELSE
    NEW.hidden_at := OLD.hidden_at;
  END IF;

  RETURN NEW;
END;
$fn$;

DROP TRIGGER IF EXISTS trg_business_images_guard ON public.business_images;
CREATE TRIGGER trg_business_images_guard
  BEFORE INSERT OR UPDATE ON public.business_images
  FOR EACH ROW EXECUTE FUNCTION public.business_images_guard_columns();

CREATE OR REPLACE FUNCTION public.htbiz_clear_column_on_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = public, pg_catalog
AS $fn$
BEGIN
  IF public.htbiz_is_privileged() THEN
    RETURN NEW;
  END IF;

  NEW := jsonb_populate_record(NEW, jsonb_build_object(TG_ARGV[0], NULL));
  RETURN NEW;
END;
$fn$;

DROP TRIGGER IF EXISTS trg_businesses_clear_suspension ON public.businesses;
CREATE TRIGGER trg_businesses_clear_suspension
  BEFORE INSERT ON public.businesses
  FOR EACH ROW EXECUTE FUNCTION public.htbiz_clear_column_on_insert('suspended_at');

DROP TRIGGER IF EXISTS trg_profiles_clear_ban ON public.profiles;
CREATE TRIGGER trg_profiles_clear_ban
  BEFORE INSERT ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.htbiz_clear_column_on_insert('banned_until');


DO $blk$
DECLARE
  existing RECORD;
BEGIN
  FOR existing IN
    SELECT tablename, policyname
      FROM pg_policies
     WHERE schemaname = 'public'
       AND tablename IN ('businesses', 'reviews', 'business_images')
       AND cmd = 'SELECT'
  LOOP
    EXECUTE format('DROP POLICY %I ON public.%I',
                   existing.policyname, existing.tablename);
  END LOOP;
END $blk$;

CREATE POLICY "businesses_select_public"
  ON public.businesses FOR SELECT
  USING (
    (deleted_at IS NULL AND (suspended_at IS NULL OR public.htbiz_is_admin()))
    OR auth.uid() = owner_id
  );

CREATE POLICY "reviews_select_public"
  ON public.reviews FOR SELECT
  USING (
    (hidden_at IS NULL OR auth.uid() = user_id OR public.htbiz_is_admin())
    AND NOT EXISTS (
      SELECT 1 FROM public.user_blocks ub
       WHERE ub.blocker_id = auth.uid()
         AND ub.blocked_id = reviews.user_id
    )
  );

CREATE POLICY "business_images_select_public"
  ON public.business_images FOR SELECT
  USING (
    hidden_at IS NULL
    OR public.htbiz_is_admin()
    OR auth.uid() IN (
      SELECT owner_id FROM public.businesses WHERE id = business_images.business_id
    )
  );


CREATE OR REPLACE FUNCTION public.update_business_review_stats()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $fn$
DECLARE
  target_business_id UUID;
  new_avg   DOUBLE PRECISION;
  new_count INTEGER;
BEGIN
  IF TG_OP = 'DELETE' THEN
    target_business_id := OLD.business_id;
  ELSE
    target_business_id := NEW.business_id;
  END IF;

  SELECT coalesce(avg(rating), 0), count(*)
    INTO new_avg, new_count
  FROM public.reviews
  WHERE business_id = target_business_id
    AND hidden_at IS NULL;

  PERFORM set_config('htbiz.privileged', 'on', true);
  UPDATE public.businesses
     SET rating = new_avg, total_reviews = new_count
   WHERE id = target_business_id;
  PERFORM set_config('htbiz.privileged', 'off', true);

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END;
$fn$;

DROP TRIGGER IF EXISTS trigger_update_business_review_stats ON public.reviews;
CREATE TRIGGER trigger_update_business_review_stats
  AFTER INSERT OR UPDATE OF rating, hidden_at OR DELETE ON public.reviews
  FOR EACH ROW EXECUTE FUNCTION public.update_business_review_stats();

SELECT set_config('htbiz.privileged', 'on', true);

WITH actual AS (
  SELECT b.id,
         coalesce(avg(r.rating), 0)::DOUBLE PRECISION AS avg_rating,
         count(r.id)::INTEGER                         AS review_count
    FROM public.businesses b
    LEFT JOIN public.reviews r ON r.business_id = b.id AND r.hidden_at IS NULL
   GROUP BY b.id
)
UPDATE public.businesses b
   SET rating = a.avg_rating, total_reviews = a.review_count
  FROM actual a
 WHERE a.id = b.id
   AND (b.total_reviews IS DISTINCT FROM a.review_count
        OR abs(coalesce(b.rating, 0) - a.avg_rating) > 0.0001);

SELECT set_config('htbiz.privileged', 'off', true);


CREATE OR REPLACE FUNCTION public.htbiz_is_banned(p_user UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $fn$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
     WHERE id = p_user AND banned_until IS NOT NULL AND banned_until > now()
  );
$fn$;

CREATE OR REPLACE FUNCTION public.htbiz_refuse_banned()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $fn$
DECLARE
  caller UUID := auth.uid();
BEGIN
  IF caller IS NULL
     OR coalesce(current_setting('htbiz.privileged', true), 'off') = 'on' THEN
    RETURN NEW;
  END IF;

  IF public.htbiz_is_banned(caller) THEN
    RAISE EXCEPTION 'Your account is suspended'
      USING ERRCODE = 'HT006';
  END IF;

  RETURN NEW;
END;
$fn$;

DROP TRIGGER IF EXISTS trg_businesses_refuse_banned ON public.businesses;
CREATE TRIGGER trg_businesses_refuse_banned
  BEFORE INSERT ON public.businesses
  FOR EACH ROW EXECUTE FUNCTION public.htbiz_refuse_banned();

DROP TRIGGER IF EXISTS trg_review_likes_refuse_banned ON public.review_likes;
CREATE TRIGGER trg_review_likes_refuse_banned
  BEFORE INSERT ON public.review_likes
  FOR EACH ROW EXECUTE FUNCTION public.htbiz_refuse_banned();

CREATE OR REPLACE FUNCTION public.save_review(
  p_business_id UUID, p_rating INTEGER, p_comment TEXT DEFAULT NULL,
  p_image_urls TEXT[] DEFAULT '{}', p_anonymous BOOLEAN DEFAULT false
) RETURNS SETOF public.reviews
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $fn$
DECLARE
  caller      UUID := auth.uid();
  biz_owner   UUID;
  existing_id UUID;
BEGIN
  IF caller IS NULL THEN
    RAISE EXCEPTION 'Sign in to review' USING ERRCODE = '42501';
  END IF;
  IF public.htbiz_is_banned(caller) THEN
    RAISE EXCEPTION 'Your account is suspended' USING ERRCODE = 'HT006';
  END IF;
  IF p_rating IS NULL OR p_rating NOT BETWEEN 1 AND 5 THEN
    RAISE EXCEPTION 'Rating must be between 1 and 5' USING ERRCODE = '23514';
  END IF;

  SELECT owner_id INTO biz_owner FROM public.businesses
   WHERE id = p_business_id AND deleted_at IS NULL;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Business unavailable' USING ERRCODE = '23503';
  END IF;

  IF biz_owner = caller THEN
    RAISE EXCEPTION 'You cannot review your own business'
      USING ERRCODE = 'HT001';
  END IF;

  PERFORM pg_advisory_xact_lock(hashtextextended(caller::text || p_business_id::text, 0));
  SELECT id INTO existing_id FROM public.reviews
    WHERE business_id = p_business_id AND user_id = caller
    ORDER BY created_at, id LIMIT 1;

  IF existing_id IS NOT NULL THEN
    RETURN QUERY UPDATE public.reviews SET
      rating = p_rating, comment = nullif(btrim(p_comment), ''),
      is_anonymous = coalesce(p_anonymous, false),
      image_urls = coalesce(p_image_urls, '{}'), image_url = p_image_urls[1]
      WHERE id = existing_id AND user_id = caller RETURNING *;
  ELSE
    PERFORM public.htbiz_consume_rate_limit(
      caller, 'review_create', 10, INTERVAL '24 hours', 'HT002',
      'You have reached the limit of 10 new reviews per day');
    RETURN QUERY INSERT INTO public.reviews
      (business_id, user_id, rating, comment, image_urls, image_url, is_anonymous)
    VALUES (p_business_id, caller, p_rating, nullif(btrim(p_comment), ''),
      coalesce(p_image_urls, '{}'), p_image_urls[1], coalesce(p_anonymous, false))
    RETURNING *;
  END IF;
END;
$fn$;


CREATE OR REPLACE FUNCTION public.htbiz_report_target_author(
  p_target_type TEXT, p_target_id UUID
) RETURNS UUID
LANGUAGE sql
STABLE
SET search_path = public, pg_catalog
AS $fn$
  SELECT CASE p_target_type
    WHEN 'review' THEN
      (SELECT r.user_id FROM public.reviews r WHERE r.id = p_target_id)
    WHEN 'business' THEN
      (SELECT b.owner_id FROM public.businesses b WHERE b.id = p_target_id)
    WHEN 'business_image' THEN
      (SELECT b.owner_id
         FROM public.business_images i
         JOIN public.businesses b ON b.id = i.business_id
        WHERE i.id = p_target_id)
    WHEN 'user' THEN
      (SELECT u.id FROM auth.users u WHERE u.id = p_target_id)
  END;
$fn$;

CREATE OR REPLACE FUNCTION public.submit_report(
  p_target_type TEXT, p_target_id UUID, p_reason TEXT, p_note TEXT DEFAULT NULL
) RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $fn$
DECLARE
  v_caller     UUID := auth.uid();
  v_note       TEXT := nullif(btrim(p_note), '');
  v_author     UUID;
  v_report_id  UUID;
  v_qualifying INTEGER;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'Sign in to report' USING ERRCODE = '42501';
  END IF;
  IF public.htbiz_is_banned(v_caller) THEN
    RAISE EXCEPTION 'Your account is suspended' USING ERRCODE = 'HT006';
  END IF;
  IF p_target_type IS NULL
     OR p_target_type NOT IN ('review', 'business', 'business_image', 'user') THEN
    RAISE EXCEPTION 'Unknown report target' USING ERRCODE = '23514';
  END IF;
  IF p_reason IS NULL
     OR p_reason NOT IN ('spam', 'fake_review', 'offensive', 'wrong_information',
                         'not_a_real_business', 'privacy', 'harassment') THEN
    RAISE EXCEPTION 'Unknown report reason' USING ERRCODE = '23514';
  END IF;
  IF char_length(v_note) > 500 THEN
    RAISE EXCEPTION 'The note is too long' USING ERRCODE = '23514';
  END IF;

  v_author := public.htbiz_report_target_author(p_target_type, p_target_id);
  IF v_author IS NULL THEN
    RAISE EXCEPTION 'That item no longer exists' USING ERRCODE = '23503';
  END IF;
  IF v_author = v_caller THEN
    RAISE EXCEPTION 'You cannot report your own content' USING ERRCODE = 'HT007';
  END IF;

  PERFORM pg_advisory_xact_lock(
    hashtextextended('report:' || p_target_type || ':' || p_target_id::text, 0));

  SELECT id INTO v_report_id FROM public.reports
   WHERE reporter_id = v_caller
     AND target_type = p_target_type
     AND target_id = p_target_id;
  IF v_report_id IS NOT NULL THEN
    RETURN v_report_id;
  END IF;

  PERFORM public.htbiz_consume_rate_limit(
    v_caller, 'report_submit', 20, INTERVAL '24 hours', 'HT008',
    'You have reached the limit of 20 reports per day');

  INSERT INTO public.reports (reporter_id, target_type, target_id, reason, note)
  VALUES (v_caller, p_target_type, p_target_id, p_reason, v_note)
  RETURNING id INTO v_report_id;

  IF p_target_type IN ('review', 'business_image') THEN
    SELECT count(DISTINCT r.reporter_id) INTO v_qualifying
      FROM public.reports r
      JOIN auth.users u ON u.id = r.reporter_id
     WHERE r.target_type = p_target_type
       AND r.target_id = p_target_id
       AND r.status = 'open'
       AND u.created_at < now() - INTERVAL '7 days';

    IF v_qualifying >= 3 THEN
      IF p_target_type = 'review' THEN
        UPDATE public.reviews SET hidden_at = now()
         WHERE id = p_target_id AND hidden_at IS NULL;
      ELSE
        UPDATE public.business_images SET hidden_at = now()
         WHERE id = p_target_id AND hidden_at IS NULL;
      END IF;

      IF FOUND THEN
        INSERT INTO public.moderation_actions
          (admin_id, action, target_type, target_id, report_id, note)
        VALUES (NULL, 'auto_hide', p_target_type, p_target_id, v_report_id,
                'Hidden after reports from 3 established accounts');
      END IF;
    END IF;
  END IF;

  RETURN v_report_id;
END;
$fn$;


CREATE OR REPLACE FUNCTION public.block_user(p_user_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $fn$
DECLARE
  v_caller UUID := auth.uid();
  v_name   TEXT;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'Sign in to block users' USING ERRCODE = '42501';
  END IF;
  IF p_user_id IS NULL OR p_user_id = v_caller THEN
    RAISE EXCEPTION 'You cannot block yourself' USING ERRCODE = '23514';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE id = p_user_id) THEN
    RAISE EXCEPTION 'That user no longer exists' USING ERRCODE = '23503';
  END IF;

  SELECT nullif(btrim(r.user_name), '') INTO v_name
    FROM public.reviews r
   WHERE r.user_id = p_user_id
     AND NOT r.is_anonymous
     AND nullif(btrim(r.user_name), '') IS NOT NULL
   ORDER BY r.created_at DESC
   LIMIT 1;

  IF v_name IS NULL THEN
    IF EXISTS (SELECT 1 FROM public.reviews WHERE user_id = p_user_id) THEN
      v_name := 'Anonymous';
    ELSE
      SELECT nullif(btrim(p.full_name), '') INTO v_name
        FROM public.profiles p WHERE p.id = p_user_id;
    END IF;
  END IF;

  INSERT INTO public.user_blocks (blocker_id, blocked_id, blocked_name)
  VALUES (v_caller, p_user_id, left(coalesce(v_name, 'HTBiz user'), 120))
  ON CONFLICT (blocker_id, blocked_id) DO NOTHING;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.unblock_user(p_user_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $fn$
DECLARE
  v_caller UUID := auth.uid();
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'Sign in to unblock users' USING ERRCODE = '42501';
  END IF;

  DELETE FROM public.user_blocks
   WHERE blocker_id = v_caller AND blocked_id = p_user_id;
END;
$fn$;


CREATE OR REPLACE FUNCTION public.admin_list_reports(
  p_status TEXT DEFAULT 'open',
  p_limit INTEGER DEFAULT 50,
  p_before TIMESTAMPTZ DEFAULT NULL
) RETURNS TABLE (
  report_id             UUID,
  target_type           TEXT,
  target_id             UUID,
  reason                TEXT,
  note                  TEXT,
  status                TEXT,
  created_at            TIMESTAMPTZ,
  reporter_id           UUID,
  target_author_id      UUID,
  target_author_name    TEXT,
  review_comment        TEXT,
  review_rating         INTEGER,
  business_id           UUID,
  business_name         TEXT,
  image_url             TEXT,
  target_hidden         BOOLEAN,
  reporter_count        INTEGER,
  author_actioned_count INTEGER
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $fn$
#variable_conflict use_column
DECLARE
  v_status TEXT := coalesce(p_status, 'open');
BEGIN
  IF NOT public.htbiz_is_admin() THEN
    RAISE EXCEPTION 'Administrator access required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH picked AS (
    SELECT r.*
      FROM public.reports r
     WHERE r.status = v_status
       AND (p_before IS NULL OR r.created_at < p_before)
     ORDER BY CASE WHEN v_status = 'open' THEN r.created_at END ASC,
              r.created_at DESC,
              r.id
     LIMIT least(greatest(coalesce(p_limit, 50), 1), 200)
  )
  SELECT p.id,
         p.target_type,
         p.target_id,
         p.reason,
         p.note,
         p.status,
         p.created_at,
         p.reporter_id,
         s.author_id,
         coalesce(
           (SELECT nullif(btrim(pr.full_name), '')
              FROM public.profiles pr WHERE pr.id = s.author_id),
           s.author_name),
         s.review_comment,
         s.review_rating,
         s.business_id,
         s.business_name,
         s.image_url,
         coalesce(s.hidden, false),
         (SELECT count(DISTINCT o.reporter_id)::INTEGER
            FROM public.reports o
           WHERE o.target_type = p.target_type
             AND o.target_id = p.target_id
             AND o.status = 'open'),
         CASE WHEN s.author_id IS NULL THEN 0 ELSE
           (SELECT count(*)::INTEGER
              FROM public.reports a
             WHERE a.status = 'actioned'
               AND public.htbiz_report_target_author(a.target_type, a.target_id)
                   = s.author_id)
         END
    FROM picked p
    LEFT JOIN LATERAL (
      SELECT rv.user_id AS author_id,
             rv.user_name AS author_name,
             rv.comment AS review_comment,
             rv.rating AS review_rating,
             rv.business_id AS business_id,
             b.name AS business_name,
             coalesce(rv.image_urls[1], rv.image_url) AS image_url,
             rv.hidden_at IS NOT NULL AS hidden
        FROM public.reviews rv
        LEFT JOIN public.businesses b ON b.id = rv.business_id
       WHERE p.target_type = 'review' AND rv.id = p.target_id
      UNION ALL
      SELECT b.owner_id, NULL, NULL, NULL, b.id, b.name, b.image_url,
             b.suspended_at IS NOT NULL
        FROM public.businesses b
       WHERE p.target_type = 'business' AND b.id = p.target_id
      UNION ALL
      SELECT b.owner_id, NULL, NULL, NULL, b.id, b.name, i.image_url,
             i.hidden_at IS NOT NULL
        FROM public.business_images i
        JOIN public.businesses b ON b.id = i.business_id
       WHERE p.target_type = 'business_image' AND i.id = p.target_id
      UNION ALL
      SELECT u.id, NULL, NULL, NULL, NULL, NULL, NULL,
             coalesce(pr.banned_until > now(), false)
        FROM auth.users u
        LEFT JOIN public.profiles pr ON pr.id = u.id
       WHERE p.target_type = 'user' AND u.id = p.target_id
    ) s ON true
   ORDER BY CASE WHEN v_status = 'open' THEN p.created_at END ASC,
            p.created_at DESC,
            p.id;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.admin_resolve_report(
  p_report_id UUID, p_action TEXT, p_note TEXT DEFAULT NULL
) RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $fn$
DECLARE
  v_caller       UUID := auth.uid();
  v_note         TEXT := nullif(btrim(p_note), '');
  v_report       public.reports%ROWTYPE;
  v_author       UUID;
  v_business_id  UUID;
  v_business     TEXT;
  v_review_id    UUID;
  v_status       TEXT;
  v_logged       TEXT;
  v_log_type     TEXT;
  v_log_target   UUID;
  v_resolved     INTEGER;
  v_reporter_msg TEXT;
  v_author_title TEXT;
  v_author_body  TEXT;
BEGIN
  IF NOT public.htbiz_is_admin() THEN
    RAISE EXCEPTION 'Administrator access required' USING ERRCODE = '42501';
  END IF;
  IF p_action IS NULL
     OR p_action NOT IN ('dismiss', 'hide_content', 'suspend_business',
                         'ban_user_7d', 'ban_user_permanent') THEN
    RAISE EXCEPTION 'Unknown moderation action' USING ERRCODE = '23514';
  END IF;
  IF char_length(v_note) > 500 THEN
    RAISE EXCEPTION 'The note is too long' USING ERRCODE = '23514';
  END IF;

  SELECT * INTO v_report FROM public.reports WHERE id = p_report_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Report not found' USING ERRCODE = '23503';
  END IF;

  PERFORM pg_advisory_xact_lock(
    hashtextextended('report:' || v_report.target_type || ':'
                     || v_report.target_id::text, 0));

  SELECT * INTO v_report FROM public.reports WHERE id = p_report_id FOR UPDATE;
  IF v_report.status <> 'open' THEN
    RETURN 0;
  END IF;

  v_author := public.htbiz_report_target_author(v_report.target_type, v_report.target_id);

  IF v_report.target_type = 'review' THEN
    SELECT r.id, r.business_id INTO v_review_id, v_business_id
      FROM public.reviews r WHERE r.id = v_report.target_id;
  ELSIF v_report.target_type = 'business' THEN
    SELECT b.id INTO v_business_id
      FROM public.businesses b WHERE b.id = v_report.target_id;
  ELSIF v_report.target_type = 'business_image' THEN
    SELECT i.business_id INTO v_business_id
      FROM public.business_images i WHERE i.id = v_report.target_id;
  END IF;
  SELECT b.name INTO v_business FROM public.businesses b WHERE b.id = v_business_id;

  IF p_action = 'dismiss' THEN
    v_status     := 'dismissed';
    v_logged     := 'dismiss_report';
    v_log_type   := v_report.target_type;
    v_log_target := v_report.target_id;

  ELSIF p_action = 'hide_content' THEN
    IF v_report.target_type = 'review' THEN
      UPDATE public.reviews SET hidden_at = coalesce(hidden_at, now())
       WHERE id = v_report.target_id;
      v_logged       := 'hide_review';
      v_author_title := 'Your review was hidden';
      v_author_body  := 'A moderator hid your review of '
                        || coalesce(v_business, 'a business')
                        || ' because it does not follow the community guidelines.';
    ELSIF v_report.target_type = 'business_image' THEN
      UPDATE public.business_images SET hidden_at = coalesce(hidden_at, now())
       WHERE id = v_report.target_id;
      v_logged       := 'hide_image';
      v_author_title := 'A photo was hidden';
      v_author_body  := 'A moderator hid a photo of '
                        || coalesce(v_business, 'your business')
                        || ' because it does not follow the community guidelines.';
    ELSE
      RAISE EXCEPTION 'Only a review or a photo can be hidden'
        USING ERRCODE = '23514';
    END IF;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'That item no longer exists' USING ERRCODE = '23503';
    END IF;
    v_status     := 'actioned';
    v_log_type   := v_report.target_type;
    v_log_target := v_report.target_id;

  ELSIF p_action = 'suspend_business' THEN
    IF v_report.target_type <> 'business' THEN
      RAISE EXCEPTION 'Only a business can be suspended' USING ERRCODE = '23514';
    END IF;
    UPDATE public.businesses SET suspended_at = coalesce(suspended_at, now())
     WHERE id = v_report.target_id;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'That item no longer exists' USING ERRCODE = '23503';
    END IF;
    v_status       := 'actioned';
    v_logged       := 'suspend_business';
    v_log_type     := 'business';
    v_log_target   := v_report.target_id;
    v_author_title := coalesce(v_business, 'Your business') || ' was suspended';
    v_author_body  := 'A moderator suspended this listing because it does not follow the community guidelines. It is hidden from other users.';

  ELSE
    IF v_author IS NULL THEN
      RAISE EXCEPTION 'That user no longer exists' USING ERRCODE = '23503';
    END IF;
    UPDATE public.profiles
       SET banned_until = greatest(
             coalesce(banned_until, '-infinity'::TIMESTAMPTZ),
             CASE WHEN p_action = 'ban_user_7d'
                  THEN now() + INTERVAL '7 days'
                  ELSE 'infinity'::TIMESTAMPTZ END)
     WHERE id = v_author;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'That user has no profile' USING ERRCODE = '23503';
    END IF;
    v_status       := 'actioned';
    v_logged       := 'ban_user';
    v_log_type     := 'user';
    v_log_target   := v_author;
    v_author_title := 'Your account was suspended';
    v_author_body  := CASE WHEN p_action = 'ban_user_7d'
      THEN 'Because of a community guidelines violation, your account cannot post reviews, add businesses, like reviews or send reports for 7 days.'
      ELSE 'Because of a community guidelines violation, your account can no longer post reviews, add businesses, like reviews or send reports.'
    END;
  END IF;

  v_reporter_msg := CASE WHEN v_status = 'dismissed'
    THEN 'We reviewed your report and found no violation of the community guidelines.'
    ELSE 'We reviewed your report and took action. Thank you for helping keep HTBiz safe.'
  END;

  WITH closed AS (
    UPDATE public.reports
       SET status = v_status,
           resolved_by = v_caller,
           resolved_at = now(),
           resolution_note = v_note
     WHERE target_type = v_report.target_type
       AND target_id = v_report.target_id
       AND status = 'open'
    RETURNING reporter_id
  )
  INSERT INTO public.notifications
    (user_id, type, title, body, business_id, review_id, is_read)
  SELECT DISTINCT c.reporter_id, 'report_resolved', 'Your report was reviewed',
         v_reporter_msg, v_business_id, v_review_id, false
    FROM closed c;
  GET DIAGNOSTICS v_resolved = ROW_COUNT;

  INSERT INTO public.moderation_actions
    (admin_id, action, target_type, target_id, report_id, note)
  VALUES (v_caller, v_logged, v_log_type, v_log_target, v_report.id, v_note);

  IF v_author_title IS NOT NULL AND v_author IS NOT NULL THEN
    INSERT INTO public.notifications
      (user_id, type, title, body, business_id, review_id, is_read)
    VALUES (v_author, 'moderation_action', v_author_title, v_author_body,
            v_business_id, v_review_id, false);
  END IF;

  RETURN v_resolved;
END;
$fn$;

CREATE OR REPLACE FUNCTION public.admin_restore(
  p_target_type TEXT, p_target_id UUID, p_note TEXT DEFAULT NULL
) RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $fn$
DECLARE
  v_caller UUID := auth.uid();
  v_note   TEXT := nullif(btrim(p_note), '');
  v_action TEXT;
BEGIN
  IF NOT public.htbiz_is_admin() THEN
    RAISE EXCEPTION 'Administrator access required' USING ERRCODE = '42501';
  END IF;
  IF char_length(v_note) > 500 THEN
    RAISE EXCEPTION 'The note is too long' USING ERRCODE = '23514';
  END IF;

  IF p_target_type = 'review' THEN
    UPDATE public.reviews SET hidden_at = NULL WHERE id = p_target_id;
    v_action := 'restore_review';
  ELSIF p_target_type = 'business_image' THEN
    UPDATE public.business_images SET hidden_at = NULL WHERE id = p_target_id;
    v_action := 'restore_image';
  ELSIF p_target_type = 'business' THEN
    UPDATE public.businesses SET suspended_at = NULL WHERE id = p_target_id;
    v_action := 'restore_business';
  ELSIF p_target_type = 'user' THEN
    UPDATE public.profiles SET banned_until = NULL WHERE id = p_target_id;
    v_action := 'unban_user';
  ELSE
    RAISE EXCEPTION 'Unknown restore target' USING ERRCODE = '23514';
  END IF;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'That item no longer exists' USING ERRCODE = '23503';
  END IF;

  INSERT INTO public.moderation_actions
    (admin_id, action, target_type, target_id, report_id, note)
  VALUES (v_caller, v_action, p_target_type, p_target_id, NULL, v_note);
END;
$fn$;

CREATE OR REPLACE FUNCTION public.admin_list_pending_verifications()
RETURNS TABLE (
  business_id    UUID,
  name           TEXT,
  category       TEXT,
  address        TEXT,
  owner_id       UUID,
  submitted_at   TIMESTAMPTZ,
  patent_doc_url TEXT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $fn$
#variable_conflict use_column
BEGIN
  IF NOT public.htbiz_is_admin() THEN
    RAISE EXCEPTION 'Administrator access required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT b.id,
         b.name,
         b.category,
         b.address,
         b.owner_id,
         coalesce(b.verification_submitted_at, b.created_at),
         b.patent_doc_url
    FROM public.businesses b
   WHERE b.verification_status = 'pending'
     AND b.deleted_at IS NULL
   ORDER BY coalesce(b.verification_submitted_at, b.created_at), b.id;
END;
$fn$;


DO $blk$
DECLARE
  entry RECORD;
BEGIN
  FOR entry IN
    SELECT * FROM (VALUES
      ('server',    'public.moderation_actions_append_only()'),
      ('server',    'public.business_images_guard_columns()'),
      ('server',    'public.htbiz_clear_column_on_insert()'),
      ('server',    'public.htbiz_refuse_banned()'),
      ('server',    'public.htbiz_is_banned(uuid)'),
      ('server',    'public.htbiz_report_target_author(text,uuid)'),
      ('signed_in', 'public.save_review(uuid,integer,text,text[],boolean)'),
      ('signed_in', 'public.submit_report(text,uuid,text,text)'),
      ('signed_in', 'public.block_user(uuid)'),
      ('signed_in', 'public.unblock_user(uuid)'),
      ('signed_in', 'public.admin_list_reports(text,integer,timestamptz)'),
      ('signed_in', 'public.admin_resolve_report(uuid,text,text)'),
      ('signed_in', 'public.admin_restore(text,uuid,text)'),
      ('signed_in', 'public.admin_list_pending_verifications()')
    ) AS t(audience, signature)
  LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated',
                   entry.signature);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', entry.signature);
    IF entry.audience = 'signed_in' THEN
      EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated', entry.signature);
    END IF;
  END LOOP;
END $blk$;

COMMIT;
