\set ON_ERROR_STOP on

RESET ROLE;
SELECT test_logout();

SELECT test_ok(
  (SELECT count(*) = 4 FROM information_schema.columns
    WHERE table_schema = 'public'
      AND (table_name, column_name) IN (('reviews', 'hidden_at'),
                                        ('business_images', 'hidden_at'),
                                        ('businesses', 'suspended_at'),
                                        ('profiles', 'banned_until'))),
  'the moderation columns exist');

SELECT test_ok(
  (SELECT bool_and(has_function_privilege('authenticated', f::regprocedure, 'EXECUTE')
                   AND NOT has_function_privilege('anon', f::regprocedure, 'EXECUTE'))
     FROM unnest(ARRAY[
       'public.submit_report(text,uuid,text,text)',
       'public.block_user(uuid)',
       'public.unblock_user(uuid)',
       'public.admin_list_reports(text,integer,timestamptz)',
       'public.admin_resolve_report(uuid,text,text)',
       'public.admin_restore(text,uuid,text)',
       'public.admin_list_pending_verifications()',
       'public.save_review(uuid,integer,text,text[],boolean)'
     ]) AS f),
  'the moderation RPCs are executable when signed in and never by anon');

SELECT test_ok(NOT EXISTS (
  SELECT 1
    FROM pg_proc p
   WHERE p.pronamespace = 'public'::regnamespace
     AND (p.prorettype = 'pg_catalog.trigger'::regtype
          OR p.proname IN ('htbiz_is_banned', 'htbiz_report_target_author',
                           'htbiz_consume_rate_limit'))
     AND (has_function_privilege('anon', p.oid, 'EXECUTE')
          OR has_function_privilege('authenticated', p.oid, 'EXECUTE'))
), 'no trigger or internal moderation function is executable through the API');

SELECT test_ok(NOT EXISTS (
  SELECT 1
    FROM pg_proc p
   WHERE p.pronamespace = 'public'::regnamespace
     AND p.proname NOT IN ('htbiz_is_admin', 'test_login', 'test_ok', 'test_logout')
     AND NOT EXISTS (SELECT 1 FROM pg_depend d
                      WHERE d.objid = p.oid AND d.deptype = 'e')
     AND has_function_privilege('anon', p.oid, 'EXECUTE')
), 'anon can still execute nothing in public except htbiz_is_admin');

SELECT test_ok(
  (SELECT count(*) = 1 AND bool_and(c.confdeltype = t.deltype)
     FROM pg_constraint c
     JOIN pg_attribute a ON a.attrelid = c.conrelid AND a.attnum = c.conkey[1]
    WHERE c.conrelid = ('public.' || t.tbl)::regclass
      AND c.contype = 'f'
      AND c.confrelid = 'auth.users'::regclass
      AND a.attname = t.col),
  format('%s.%s follows the deletion of its account', t.tbl, t.col))
  FROM (VALUES
    ('reports',            'reporter_id', 'c'::"char"),
    ('reports',            'resolved_by', 'n'::"char"),
    ('user_blocks',        'blocker_id',  'c'::"char"),
    ('user_blocks',        'blocked_id',  'c'::"char"),
    ('moderation_actions', 'admin_id',    'n'::"char")
  ) AS t(tbl, col, deltype);

SELECT test_ok(
  (SELECT rating = 3 AND total_reviews = 2 FROM public.businesses
    WHERE id = 'b0000000-0000-0000-0000-000000000001'),
  'fixture: the moderated business starts at 3.0 from 2 reviews');

SELECT test_logout();
SET ROLE anon;
DO $$
BEGIN
  PERFORM public.submit_report('review', 'b2200000-0000-0000-0000-000000000001', 'spam');
  RAISE EXCEPTION 'FAIL  anon submitted a report';
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'PASS  anon cannot submit a report';
END $$;
RESET ROLE;

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000003');

DO $$
DECLARE
  first_id  UUID;
  second_id UUID;
BEGIN
  first_id := public.submit_report(
    'review', 'b2200000-0000-0000-0000-000000000001', 'spam', '  Obvious spam  ');
  second_id := public.submit_report(
    'review', 'b2200000-0000-0000-0000-000000000001', 'offensive');
  PERFORM test_ok(first_id IS NOT NULL AND first_id = second_id,
    'reporting the same content twice returns the same report');
END $$;

SELECT test_ok(
  (SELECT count(*) = 1 AND max(note) = 'Obvious spam' AND max(reason) = 'spam'
          AND max(status) = 'open'
     FROM public.reports
    WHERE target_id = 'b2200000-0000-0000-0000-000000000001'),
  'a repeated report adds no row and keeps the first reason');

DO $$
BEGIN
  PERFORM public.submit_report('review', 'b2200000-0000-0000-0000-000000000002', 'boring');
  RAISE EXCEPTION 'FAIL  an unknown reason was accepted';
EXCEPTION WHEN check_violation THEN
  RAISE NOTICE 'PASS  an unknown reason is refused';
END $$;

DO $$
BEGIN
  PERFORM public.submit_report('comment', 'b2200000-0000-0000-0000-000000000002', 'spam');
  RAISE EXCEPTION 'FAIL  an unknown target type was accepted';
EXCEPTION WHEN check_violation THEN
  RAISE NOTICE 'PASS  an unknown target type is refused';
END $$;

DO $$
BEGIN
  PERFORM public.submit_report('review', 'b2200000-0000-0000-0000-0000000000ff', 'spam');
  RAISE EXCEPTION 'FAIL  a report on a missing review was accepted';
EXCEPTION WHEN foreign_key_violation THEN
  RAISE NOTICE 'PASS  a report needs an existing target';
END $$;

DO $$
BEGIN
  PERFORM public.submit_report(
    'review', 'b2200000-0000-0000-0000-000000000002', 'spam', repeat('x', 501));
  RAISE EXCEPTION 'FAIL  a 501 character note was accepted';
EXCEPTION WHEN check_violation THEN
  RAISE NOTICE 'PASS  a report note is limited to 500 characters';
END $$;

DO $$
BEGIN
  INSERT INTO public.reports (reporter_id, target_type, target_id, reason)
  VALUES ('a1000000-0000-0000-0000-000000000003', 'review',
          'b2200000-0000-0000-0000-000000000002', 'spam');
  RAISE EXCEPTION 'FAIL  a client inserted a report directly';
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'PASS  a client cannot insert a report directly';
END $$;

DO $$
BEGIN
  UPDATE public.reports SET status = 'dismissed'
   WHERE reporter_id = 'a1000000-0000-0000-0000-000000000003';
  RAISE EXCEPTION 'FAIL  a client updated a report directly';
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'PASS  a client cannot update a report directly';
END $$;

SELECT test_login('a1000000-0000-0000-0000-000000000002');
DO $$
BEGIN
  PERFORM public.submit_report('review', 'b2200000-0000-0000-0000-000000000001', 'spam');
  RAISE EXCEPTION 'FAIL  an author reported their own review';
EXCEPTION WHEN SQLSTATE 'HT007' THEN
  RAISE NOTICE 'PASS  an author cannot report their own review';
END $$;

DO $$
BEGIN
  PERFORM public.submit_report('user', 'a1000000-0000-0000-0000-000000000002', 'spam');
  RAISE EXCEPTION 'FAIL  a user reported themselves';
EXCEPTION WHEN SQLSTATE 'HT007' THEN
  RAISE NOTICE 'PASS  a user cannot report themselves';
END $$;

SELECT test_login('a1000000-0000-0000-0000-000000000001');
DO $$
BEGIN
  PERFORM public.submit_report('business', 'b0000000-0000-0000-0000-000000000001', 'spam');
  RAISE EXCEPTION 'FAIL  an owner reported their own business';
EXCEPTION WHEN SQLSTATE 'HT007' THEN
  RAISE NOTICE 'PASS  an owner cannot report their own business';
END $$;

DO $$
BEGIN
  PERFORM public.submit_report(
    'business_image', 'b1100000-0000-0000-0000-000000000001', 'spam');
  RAISE EXCEPTION 'FAIL  an owner reported a photo of their own business';
EXCEPTION WHEN SQLSTATE 'HT007' THEN
  RAISE NOTICE 'PASS  an owner cannot report a photo of their own business';
END $$;

SELECT test_login('a1000000-0000-0000-0000-000000000004');
SELECT test_ok((SELECT count(*) = 0 FROM public.reports),
  'a user cannot read the reports of somebody else');

SELECT test_login('a1000000-0000-0000-0000-000000000007');
SELECT public.submit_report('review', 'b2200000-0000-0000-0000-000000000001', 'spam');
SELECT test_login('a1000000-0000-0000-0000-000000000004');
SELECT public.submit_report('review', 'b2200000-0000-0000-0000-000000000001', 'fake_review');

RESET ROLE;
SELECT test_ok(
  (SELECT hidden_at IS NULL FROM public.reviews
    WHERE id = 'b2200000-0000-0000-0000-000000000001'),
  'two established reporters and one new account do not hide a review');
SELECT test_ok(NOT EXISTS (
  SELECT 1 FROM public.moderation_actions WHERE action = 'auto_hide'),
  'nothing is logged before the auto-hide threshold');

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000005');
SELECT public.submit_report('review', 'b2200000-0000-0000-0000-000000000001', 'offensive');

RESET ROLE;
SELECT test_ok(
  (SELECT hidden_at IS NOT NULL FROM public.reviews
    WHERE id = 'b2200000-0000-0000-0000-000000000001'),
  'the third established reporter hides the review');
SELECT test_ok(
  (SELECT count(*) = 1 AND bool_and(admin_id IS NULL) AND bool_and(report_id IS NOT NULL)
     FROM public.moderation_actions
    WHERE action = 'auto_hide'
      AND target_type = 'review'
      AND target_id = 'b2200000-0000-0000-0000-000000000001'),
  'the auto-hide is logged without an admin');
SELECT test_ok(
  (SELECT rating = 5 AND total_reviews = 1 FROM public.businesses
    WHERE id = 'b0000000-0000-0000-0000-000000000001'),
  'a hidden review leaves the rating rollup');
SELECT test_ok(
  (SELECT count(*) = 4 FROM public.rate_limit_events
    WHERE action = 'report_submit'
      AND user_id IN ('a1000000-0000-0000-0000-000000000003',
                      'a1000000-0000-0000-0000-000000000004',
                      'a1000000-0000-0000-0000-000000000005',
                      'a1000000-0000-0000-0000-000000000007')),
  'each new report is counted once and a repeated report is not counted');

SELECT test_logout();
SET ROLE anon;
SELECT test_ok(
  NOT EXISTS (SELECT 1 FROM public.reviews
               WHERE id = 'b2200000-0000-0000-0000-000000000001')
  AND EXISTS (SELECT 1 FROM public.reviews
               WHERE id = 'b2200000-0000-0000-0000-000000000002'),
  'anon no longer reads the hidden review and still reads the others');
RESET ROLE;

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000006');
SELECT test_ok(NOT EXISTS (
  SELECT 1 FROM public.reviews WHERE id = 'b2200000-0000-0000-0000-000000000001'),
  'another user no longer reads the hidden review');

SELECT test_login('a1000000-0000-0000-0000-000000000001');
SELECT test_ok(NOT EXISTS (
  SELECT 1 FROM public.reviews WHERE id = 'b2200000-0000-0000-0000-000000000001'),
  'the business owner no longer reads the hidden review');

SELECT test_login('a1000000-0000-0000-0000-000000000002');
SELECT test_ok(
  (SELECT hidden_at IS NOT NULL FROM public.reviews
    WHERE id = 'b2200000-0000-0000-0000-000000000001'),
  'the author still reads their hidden review and sees that it is hidden');

SELECT test_login('a1000000-0000-0000-0000-000000000008');
SELECT test_ok(EXISTS (
  SELECT 1 FROM public.reviews WHERE id = 'b2200000-0000-0000-0000-000000000001'),
  'an admin still reads the hidden review');

SELECT test_login('a1000000-0000-0000-0000-000000000009');
DO $$
BEGIN
  FOR n IN 1..20 LOOP
    PERFORM public.submit_report(
      'user', ('c1000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid,
      'spam');
  END LOOP;
  RAISE NOTICE 'PASS  20 reports in a day are accepted';
END $$;

DO $$
BEGIN
  PERFORM public.submit_report('user', 'c1000000-0000-0000-0000-000000000021', 'spam');
  RAISE EXCEPTION 'FAIL  a 21st report in a day was accepted';
EXCEPTION WHEN SQLSTATE 'HT008' THEN
  RAISE NOTICE 'PASS  the 21st report in a day is refused';
END $$;

SELECT test_ok(
  public.submit_report('user', 'c1000000-0000-0000-0000-000000000001', 'spam') IS NOT NULL,
  'repeating an existing report still answers at the limit');

RESET ROLE;
SELECT test_ok(
  (SELECT count(*) = 20 FROM public.rate_limit_events
    WHERE user_id = 'a1000000-0000-0000-0000-000000000009'
      AND action = 'report_submit'),
  'the report limit is kept in the rate limit ledger');

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000003');

DO $$
BEGIN
  PERFORM * FROM public.admin_list_reports('open', 50, NULL);
  RAISE EXCEPTION 'FAIL  a non-admin listed reports';
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'PASS  a non-admin cannot list reports';
END $$;

DO $$
BEGIN
  PERFORM public.admin_resolve_report(
    (SELECT id FROM public.reports LIMIT 1), 'dismiss', NULL);
  RAISE EXCEPTION 'FAIL  a non-admin resolved a report';
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'PASS  a non-admin cannot resolve a report';
END $$;

DO $$
BEGIN
  PERFORM public.admin_restore('review', 'b2200000-0000-0000-0000-000000000001', NULL);
  RAISE EXCEPTION 'FAIL  a non-admin restored a review';
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'PASS  a non-admin cannot restore content';
END $$;

DO $$
BEGIN
  PERFORM * FROM public.admin_list_pending_verifications();
  RAISE EXCEPTION 'FAIL  a non-admin listed pending verifications';
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'PASS  a non-admin cannot list pending verifications';
END $$;

SELECT test_ok((SELECT count(*) = 0 FROM public.moderation_actions),
  'a non-admin cannot read the moderation log');

SELECT test_login('a1000000-0000-0000-0000-000000000008');

SELECT test_ok(
  (SELECT count(*) = 4
          AND bool_and(reporter_count = 4)
          AND bool_and(review_comment = 'Terrible scam')
          AND bool_and(review_rating = 1)
          AND bool_and(business_name = 'Mache Moderation')
          AND bool_and(target_author_id = 'a1000000-0000-0000-0000-000000000002')
          AND bool_and(target_author_name = 'Wally Writer')
          AND bool_and(target_hidden)
          AND bool_and(author_actioned_count = 0)
     FROM public.admin_list_reports('open', 50, NULL)
    WHERE target_id = 'b2200000-0000-0000-0000-000000000001'),
  'the admin queue shows each report with its snapshot, reporter count and history');

SELECT test_ok(
  (SELECT count(*) = 24 FROM public.admin_list_reports()),
  'the admin queue lists every open report');

SELECT test_ok(NOT EXISTS (
  SELECT 1
    FROM (SELECT l.created_at,
                 lag(l.created_at) OVER (ORDER BY l.ordinality) AS previous
            FROM public.admin_list_reports() WITH ORDINALITY AS l) x
   WHERE x.previous > x.created_at
), 'open reports come oldest first');

SELECT test_ok(
  (SELECT count(*) = 5 FROM public.admin_list_reports('open', 5, NULL)),
  'the admin queue respects the limit');

SELECT test_ok(
  (SELECT count(*) > 0 FROM public.moderation_actions),
  'an admin reads the moderation log');

SELECT test_login('a1000000-0000-0000-0000-000000000006');
SELECT public.submit_report('review', 'b2200000-0000-0000-0000-000000000002', 'spam');

SELECT test_login('a1000000-0000-0000-0000-000000000008');
SELECT test_ok(
  public.admin_resolve_report(
    (SELECT id FROM public.reports
      WHERE target_id = 'b2200000-0000-0000-0000-000000000002'
        AND reporter_id = 'a1000000-0000-0000-0000-000000000006'),
    'dismiss', '  Looks fine  ') = 1,
  'dismissing resolves the report');

RESET ROLE;
SELECT test_ok(
  (SELECT status = 'dismissed'
          AND resolved_by = 'a1000000-0000-0000-0000-000000000008'
          AND resolved_at IS NOT NULL
          AND resolution_note = 'Looks fine'
     FROM public.reports
    WHERE target_id = 'b2200000-0000-0000-0000-000000000002'
      AND reporter_id = 'a1000000-0000-0000-0000-000000000006'),
  'a dismissed report records who resolved it, when and why');
SELECT test_ok(
  (SELECT hidden_at IS NULL FROM public.reviews
    WHERE id = 'b2200000-0000-0000-0000-000000000002'),
  'dismissing leaves the content alone');
SELECT test_ok(EXISTS (
  SELECT 1 FROM public.moderation_actions
   WHERE action = 'dismiss_report'
     AND admin_id = 'a1000000-0000-0000-0000-000000000008'
     AND target_id = 'b2200000-0000-0000-0000-000000000002'
     AND report_id IS NOT NULL
     AND note = 'Looks fine'),
  'dismissing is logged');
SELECT test_ok(EXISTS (
  SELECT 1 FROM public.notifications
   WHERE user_id = 'a1000000-0000-0000-0000-000000000006'
     AND type = 'report_resolved'
     AND review_id = 'b2200000-0000-0000-0000-000000000002'),
  'the reporter is told the report was reviewed');

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000003');
SELECT public.submit_report('review', 'b2200000-0000-0000-0000-000000000003', 'offensive');

SELECT test_login('a1000000-0000-0000-0000-000000000008');
SELECT public.admin_resolve_report(
  (SELECT id FROM public.reports
    WHERE target_id = 'b2200000-0000-0000-0000-000000000003'),
  'hide_content', 'Insults');

RESET ROLE;
SELECT test_ok(
  (SELECT hidden_at IS NOT NULL FROM public.reviews
    WHERE id = 'b2200000-0000-0000-0000-000000000003')
  AND (SELECT status = 'actioned' FROM public.reports
        WHERE target_id = 'b2200000-0000-0000-0000-000000000003'),
  'hide_content hides the review and actions the report');
SELECT test_ok(EXISTS (
  SELECT 1 FROM public.moderation_actions
   WHERE action = 'hide_review'
     AND admin_id = 'a1000000-0000-0000-0000-000000000008'
     AND target_id = 'b2200000-0000-0000-0000-000000000003'),
  'hiding a review is logged');
SELECT test_ok(EXISTS (
  SELECT 1 FROM public.notifications
   WHERE user_id = 'a1000000-0000-0000-0000-000000000002'
     AND type = 'moderation_action'
     AND review_id = 'b2200000-0000-0000-0000-000000000003'),
  'the author is told their review was hidden');
SELECT test_ok(
  (SELECT rating = 4 AND total_reviews = 1 FROM public.businesses
    WHERE id = 'b0000000-0000-0000-0000-000000000002'),
  'the rollup follows a review hidden by an admin');

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000004');
SELECT public.submit_report(
  'business_image', 'b1100000-0000-0000-0000-000000000001', 'offensive');

SELECT test_login('a1000000-0000-0000-0000-000000000008');
SELECT public.admin_resolve_report(
  (SELECT id FROM public.reports
    WHERE target_id = 'b1100000-0000-0000-0000-000000000001'),
  'hide_content', NULL);

RESET ROLE;
SELECT test_ok(
  (SELECT hidden_at IS NOT NULL FROM public.business_images
    WHERE id = 'b1100000-0000-0000-0000-000000000001')
  AND EXISTS (SELECT 1 FROM public.moderation_actions
               WHERE action = 'hide_image'
                 AND target_id = 'b1100000-0000-0000-0000-000000000001'),
  'hide_content hides the photo and logs it');

SELECT test_logout();
SET ROLE anon;
SELECT test_ok(NOT EXISTS (
  SELECT 1 FROM public.business_images
   WHERE id = 'b1100000-0000-0000-0000-000000000001'),
  'anon no longer reads the hidden photo');
RESET ROLE;

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000004');
SELECT test_ok(NOT EXISTS (
  SELECT 1 FROM public.business_images
   WHERE id = 'b1100000-0000-0000-0000-000000000001'),
  'another user no longer reads the hidden photo');
SELECT test_login('a1000000-0000-0000-0000-000000000001');
SELECT test_ok(EXISTS (
  SELECT 1 FROM public.business_images
   WHERE id = 'b1100000-0000-0000-0000-000000000001'),
  'the business owner still reads the hidden photo');

SELECT test_login('a1000000-0000-0000-0000-000000000005');
SELECT public.submit_report(
  'business', 'b0000000-0000-0000-0000-000000000002', 'not_a_real_business');

SELECT test_login('a1000000-0000-0000-0000-000000000008');
SELECT public.admin_resolve_report(
  (SELECT id FROM public.reports
    WHERE target_id = 'b0000000-0000-0000-0000-000000000002'),
  'suspend_business', 'Fake listing');
SELECT test_ok(EXISTS (
  SELECT 1 FROM public.businesses WHERE id = 'b0000000-0000-0000-0000-000000000002'),
  'an admin still reads a suspended business');

RESET ROLE;
SELECT test_ok(
  (SELECT suspended_at IS NOT NULL FROM public.businesses
    WHERE id = 'b0000000-0000-0000-0000-000000000002')
  AND EXISTS (SELECT 1 FROM public.moderation_actions
               WHERE action = 'suspend_business'
                 AND target_id = 'b0000000-0000-0000-0000-000000000002'
                 AND note = 'Fake listing')
  AND EXISTS (SELECT 1 FROM public.notifications
               WHERE user_id = 'a1000000-0000-0000-0000-000000000001'
                 AND type = 'moderation_action'
                 AND business_id = 'b0000000-0000-0000-0000-000000000002'),
  'suspend_business suspends, logs and tells the owner');

SELECT test_logout();
SET ROLE anon;
SELECT test_ok(NOT EXISTS (
  SELECT 1 FROM public.businesses WHERE id = 'b0000000-0000-0000-0000-000000000002'),
  'anon no longer reads the suspended business');
RESET ROLE;

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000003');
SELECT test_ok(NOT EXISTS (
  SELECT 1 FROM public.businesses WHERE id = 'b0000000-0000-0000-0000-000000000002'),
  'another user no longer reads the suspended business');
SELECT test_login('a1000000-0000-0000-0000-000000000001');
SELECT test_ok(EXISTS (
  SELECT 1 FROM public.businesses WHERE id = 'b0000000-0000-0000-0000-000000000002'),
  'the owner still reads their suspended business');

SELECT test_login('a1000000-0000-0000-0000-000000000004');
SELECT public.submit_report('review', 'b2200000-0000-0000-0000-000000000002', 'fake_review');

SELECT test_login('a1000000-0000-0000-0000-000000000008');
DO $$
BEGIN
  PERFORM public.admin_resolve_report(
    (SELECT id FROM public.reports
      WHERE target_id = 'b2200000-0000-0000-0000-000000000002' AND status = 'open'),
    'suspend_business', NULL);
  RAISE EXCEPTION 'FAIL  a review report suspended a business';
EXCEPTION WHEN check_violation THEN
  RAISE NOTICE 'PASS  suspend_business only applies to a business report';
END $$;

DO $$
BEGIN
  PERFORM public.admin_resolve_report(
    (SELECT id FROM public.reports
      WHERE target_id = 'b2200000-0000-0000-0000-000000000002' AND status = 'open'),
    'delete_everything', NULL);
  RAISE EXCEPTION 'FAIL  an unknown action was accepted';
EXCEPTION WHEN check_violation THEN
  RAISE NOTICE 'PASS  an unknown action is refused';
END $$;

SELECT public.admin_resolve_report(
  (SELECT id FROM public.reports
    WHERE target_id = 'b2200000-0000-0000-0000-000000000002' AND status = 'open'),
  'dismiss', NULL);

SELECT test_ok(
  public.admin_resolve_report(
    (SELECT id FROM public.reports
      WHERE target_id = 'b2200000-0000-0000-0000-000000000001'
        AND reporter_id = 'a1000000-0000-0000-0000-000000000003'),
    'ban_user_7d', 'Scam reviews') = 4,
  'a ban resolves every open report on the same target');

SELECT test_ok(
  public.admin_resolve_report(
    (SELECT id FROM public.reports
      WHERE target_id = 'b2200000-0000-0000-0000-000000000001'
        AND reporter_id = 'a1000000-0000-0000-0000-000000000003'),
    'dismiss', NULL) = 0,
  'resolving a report that is already resolved changes nothing');

RESET ROLE;
SELECT test_ok(
  (SELECT banned_until BETWEEN now() + interval '6 days' AND now() + interval '8 days'
     FROM public.profiles WHERE id = 'a1000000-0000-0000-0000-000000000002'),
  'ban_user_7d bans the author for 7 days');
SELECT test_ok(
  (SELECT count(*) = 4 AND bool_and(status = 'actioned')
     FROM public.reports
    WHERE target_id = 'b2200000-0000-0000-0000-000000000001'),
  'every report on the banned content is actioned');
SELECT test_ok(
  (SELECT count(*) = 4 FROM public.notifications
    WHERE type = 'report_resolved'
      AND review_id = 'b2200000-0000-0000-0000-000000000001'
      AND user_id IN ('a1000000-0000-0000-0000-000000000003',
                      'a1000000-0000-0000-0000-000000000004',
                      'a1000000-0000-0000-0000-000000000005',
                      'a1000000-0000-0000-0000-000000000007')),
  'each reporter of the banned content is told');
SELECT test_ok(EXISTS (
  SELECT 1 FROM public.moderation_actions
   WHERE action = 'ban_user'
     AND target_type = 'user'
     AND target_id = 'a1000000-0000-0000-0000-000000000002'
     AND note = 'Scam reviews'),
  'the ban is logged against the user');

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000002');

DO $$
BEGIN
  PERFORM public.save_review('b0000000-0000-0000-0000-000000000001', 4, 'Changed');
  RAISE EXCEPTION 'FAIL  a banned user saved a review';
EXCEPTION WHEN SQLSTATE 'HT006' THEN
  RAISE NOTICE 'PASS  a banned user cannot save a review';
END $$;

DO $$
BEGIN
  PERFORM public.save_review('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 4, 'New one');
  RAISE EXCEPTION 'FAIL  a banned user created a review';
EXCEPTION WHEN SQLSTATE 'HT006' THEN
  RAISE NOTICE 'PASS  a banned user cannot create a review';
END $$;

DO $$
BEGIN
  INSERT INTO public.businesses (name, category, address, owner_id)
  VALUES ('Banned shop', 'Shop', 'PAP', 'a1000000-0000-0000-0000-000000000002');
  RAISE EXCEPTION 'FAIL  a banned user added a business';
EXCEPTION WHEN SQLSTATE 'HT006' THEN
  RAISE NOTICE 'PASS  a banned user cannot add a business';
END $$;

DO $$
BEGIN
  INSERT INTO public.review_likes (review_id, user_id)
  VALUES ('b2200000-0000-0000-0000-000000000002', 'a1000000-0000-0000-0000-000000000002');
  RAISE EXCEPTION 'FAIL  a banned user liked a review';
EXCEPTION WHEN SQLSTATE 'HT006' THEN
  RAISE NOTICE 'PASS  a banned user cannot like a review';
END $$;

DO $$
BEGIN
  PERFORM public.submit_report('review', 'b2200000-0000-0000-0000-000000000002', 'spam');
  RAISE EXCEPTION 'FAIL  a banned user sent a report';
EXCEPTION WHEN SQLSTATE 'HT006' THEN
  RAISE NOTICE 'PASS  a banned user cannot send a report';
END $$;

UPDATE public.profiles SET banned_until = NULL
 WHERE id = 'a1000000-0000-0000-0000-000000000002';
RESET ROLE;
SELECT test_ok(
  (SELECT banned_until > now() FROM public.profiles
    WHERE id = 'a1000000-0000-0000-0000-000000000002'),
  'a banned user cannot lift their own ban');

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000006');
SELECT public.submit_report('user', 'a1000000-0000-0000-0000-000000000002', 'harassment');

SELECT test_login('a1000000-0000-0000-0000-000000000008');
SELECT test_ok(
  (SELECT author_actioned_count = 5 AND target_author_name = 'Wally Writer'
          AND target_hidden
     FROM public.admin_list_reports()
    WHERE target_type = 'user'
      AND target_id = 'a1000000-0000-0000-0000-000000000002'),
  'the queue counts the actioned reports already held against the author');

SELECT public.admin_resolve_report(
  (SELECT id FROM public.reports
    WHERE target_type = 'user'
      AND target_id = 'a1000000-0000-0000-0000-000000000002'),
  'ban_user_permanent', NULL);

RESET ROLE;
SELECT test_ok(
  (SELECT banned_until = 'infinity'::timestamptz FROM public.profiles
    WHERE id = 'a1000000-0000-0000-0000-000000000002'),
  'ban_user_permanent bans the author permanently');

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000008');
SELECT public.admin_restore('review', 'b2200000-0000-0000-0000-000000000001', 'Appeal');
SELECT public.admin_restore('user', 'a1000000-0000-0000-0000-000000000002', 'Appeal');

DO $$
BEGIN
  PERFORM public.admin_restore('review', 'b2200000-0000-0000-0000-0000000000ff', NULL);
  RAISE EXCEPTION 'FAIL  a missing review was restored';
EXCEPTION WHEN foreign_key_violation THEN
  RAISE NOTICE 'PASS  restoring needs an existing target';
END $$;

DO $$
BEGIN
  PERFORM public.admin_restore('planet', 'b2200000-0000-0000-0000-000000000001', NULL);
  RAISE EXCEPTION 'FAIL  an unknown restore target was accepted';
EXCEPTION WHEN check_violation THEN
  RAISE NOTICE 'PASS  an unknown restore target is refused';
END $$;

SELECT test_login('a1000000-0000-0000-0000-000000000002');
SELECT test_ok(
  (SELECT count(*) = 1 FROM public.save_review(
     'b0000000-0000-0000-0000-000000000001', 2, 'Not that bad')),
  'an unbanned user can save a review again');

RESET ROLE;
SELECT test_ok(
  (SELECT hidden_at IS NULL FROM public.reviews
    WHERE id = 'b2200000-0000-0000-0000-000000000001')
  AND (SELECT banned_until IS NULL FROM public.profiles
        WHERE id = 'a1000000-0000-0000-0000-000000000002'),
  'admin_restore shows the review again and lifts the ban');
SELECT test_ok(
  (SELECT count(*) = 2 FROM public.moderation_actions
    WHERE action IN ('restore_review', 'unban_user')
      AND admin_id = 'a1000000-0000-0000-0000-000000000008'
      AND note = 'Appeal'),
  'restoring is logged');
SELECT test_ok(
  (SELECT rating = 3.5 AND total_reviews = 2 FROM public.businesses
    WHERE id = 'b0000000-0000-0000-0000-000000000001'),
  'a restored review counts in the rollup again');

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000001');
UPDATE public.businesses
   SET patent_doc_url = 'a1000000-0000-0000-0000-000000000001/patent.pdf',
       verification_status = 'pending'
 WHERE id = 'b0000000-0000-0000-0000-000000000001';

SELECT test_login('a1000000-0000-0000-0000-000000000008');
SELECT test_ok(
  (SELECT count(*) = 1
          AND bool_and(owner_id = 'a1000000-0000-0000-0000-000000000001')
          AND bool_and(patent_doc_url = 'a1000000-0000-0000-0000-000000000001/patent.pdf')
          AND bool_and(submitted_at IS NOT NULL)
     FROM public.admin_list_pending_verifications()
    WHERE business_id = 'b0000000-0000-0000-0000-000000000001'),
  'the verification queue lists a pending business with its document path');
SELECT test_ok(NOT EXISTS (
  SELECT 1 FROM public.admin_list_pending_verifications()
   WHERE business_id = 'b0000000-0000-0000-0000-000000000002'),
  'the verification queue leaves out businesses that are not pending');

SELECT test_login('a1000000-0000-0000-0000-000000000002');
UPDATE public.reviews SET hidden_at = now()
 WHERE id = 'b2200000-0000-0000-0000-000000000001';
UPDATE public.reviews SET hidden_at = NULL, comment = 'Softened'
 WHERE id = 'b2200000-0000-0000-0000-000000000003';

SELECT test_login('a1000000-0000-0000-0000-000000000001');
UPDATE public.reviews SET hidden_at = now(), owner_reply = 'Thanks'
 WHERE id = 'b2200000-0000-0000-0000-000000000002';
UPDATE public.businesses SET suspended_at = now()
 WHERE id = 'b0000000-0000-0000-0000-000000000001';
UPDATE public.businesses SET suspended_at = NULL, description = 'Still edited'
 WHERE id = 'b0000000-0000-0000-0000-000000000002';
INSERT INTO public.businesses (id, name, category, address, owner_id, suspended_at)
VALUES ('b0000000-0000-0000-0000-000000000003', 'Self suspended', 'Shop', 'PAP',
        'a1000000-0000-0000-0000-000000000001', now());
INSERT INTO public.business_images (id, business_id, image_url, hidden_at)
VALUES ('b1100000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000001',
        'https://example.test/second.jpg', now());

SELECT test_login('a1000000-0000-0000-0000-000000000003');
UPDATE public.profiles SET banned_until = 'infinity'
 WHERE id = 'a1000000-0000-0000-0000-000000000003';

SELECT test_login('a1000000-0000-0000-0000-00000000000c');
INSERT INTO public.profiles (id, email, full_name, role, banned_until)
VALUES ('a1000000-0000-0000-0000-00000000000c', 'mod-noprofile@htbiz.test',
        'Nia New', 'client', 'infinity');

RESET ROLE;
SELECT test_ok(
  (SELECT hidden_at IS NULL FROM public.reviews
    WHERE id = 'b2200000-0000-0000-0000-000000000001'),
  'an author cannot hide their own review');
SELECT test_ok(
  (SELECT hidden_at IS NOT NULL AND comment = 'Softened' FROM public.reviews
    WHERE id = 'b2200000-0000-0000-0000-000000000003'),
  'an author can edit a hidden review but cannot unhide it');
SELECT test_ok(
  (SELECT hidden_at IS NULL AND owner_reply = 'Thanks' FROM public.reviews
    WHERE id = 'b2200000-0000-0000-0000-000000000002'),
  'an owner can still reply and cannot hide a review');
SELECT test_ok(
  (SELECT suspended_at IS NULL FROM public.businesses
    WHERE id = 'b0000000-0000-0000-0000-000000000001')
  AND (SELECT suspended_at IS NOT NULL AND description = 'Still edited'
         FROM public.businesses
        WHERE id = 'b0000000-0000-0000-0000-000000000002')
  AND (SELECT suspended_at IS NULL FROM public.businesses
        WHERE id = 'b0000000-0000-0000-0000-000000000003'),
  'an owner can neither set nor lift a suspension');
SELECT test_ok(
  (SELECT hidden_at IS NULL FROM public.business_images
    WHERE id = 'b1100000-0000-0000-0000-000000000002'),
  'an owner cannot insert a photo with hidden_at set');
SELECT test_ok(
  (SELECT banned_until IS NULL FROM public.profiles
    WHERE id = 'a1000000-0000-0000-0000-000000000003')
  AND (SELECT banned_until IS NULL FROM public.profiles
        WHERE id = 'a1000000-0000-0000-0000-00000000000c'),
  'a user cannot set banned_until on insert or update');

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000008');
DO $$
BEGIN
  INSERT INTO public.moderation_actions (admin_id, action, target_type, target_id)
  VALUES ('a1000000-0000-0000-0000-000000000008', 'auto_hide', 'review',
          'b2200000-0000-0000-0000-000000000002');
  RAISE EXCEPTION 'FAIL  a client wrote to the moderation log';
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'PASS  a client cannot write to the moderation log';
END $$;

DO $$
BEGIN
  DELETE FROM public.moderation_actions;
  RAISE EXCEPTION 'FAIL  a client deleted from the moderation log';
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'PASS  a client cannot delete from the moderation log';
END $$;
RESET ROLE;

CREATE ROLE htbiz_test_auditor NOLOGIN BYPASSRLS;
GRANT USAGE ON SCHEMA public TO htbiz_test_auditor;
GRANT SELECT, UPDATE, DELETE ON public.moderation_actions TO htbiz_test_auditor;
GRANT EXECUTE ON FUNCTION public.htbiz_is_privileged() TO htbiz_test_auditor;
SET ROLE htbiz_test_auditor;
DO $$
BEGIN
  UPDATE public.moderation_actions SET note = 'rewritten';
  RAISE EXCEPTION 'FAIL  the moderation log was rewritten';
EXCEPTION WHEN insufficient_privilege THEN
  PERFORM test_ok(SQLERRM = 'The moderation log cannot be changed',
    'the moderation log refuses updates from unprivileged roles');
END $$;
DO $$
BEGIN
  DELETE FROM public.moderation_actions;
  RAISE EXCEPTION 'FAIL  the moderation log was deleted';
EXCEPTION WHEN insufficient_privilege THEN
  PERFORM test_ok(SQLERRM = 'The moderation log cannot be changed',
    'the moderation log refuses deletes from unprivileged roles');
END $$;
RESET ROLE;
DROP OWNED BY htbiz_test_auditor;
DROP ROLE htbiz_test_auditor;

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-00000000000a');
SELECT test_ok(EXISTS (
  SELECT 1 FROM public.reviews WHERE id = 'b2200000-0000-0000-0000-000000000002'),
  'fixture: the blocker reads the review before blocking');

SELECT public.block_user('a1000000-0000-0000-0000-000000000005');
SELECT public.block_user('a1000000-0000-0000-0000-000000000005');
SELECT public.block_user('a1000000-0000-0000-0000-000000000006');
SELECT public.block_user('c1000000-0000-0000-0000-000000000001');

SELECT test_ok(NOT EXISTS (
  SELECT 1 FROM public.reviews WHERE user_id = 'a1000000-0000-0000-0000-000000000005'),
  'reviews of a blocked user are no longer returned to the blocker');

SELECT test_ok(
  (SELECT count(*) = 3 FROM public.user_blocks)
  AND (SELECT blocked_name = 'Oscar Three' FROM public.user_blocks
        WHERE blocked_id = 'a1000000-0000-0000-0000-000000000005')
  AND (SELECT blocked_name = 'Anonymous' FROM public.user_blocks
        WHERE blocked_id = 'a1000000-0000-0000-0000-000000000006')
  AND (SELECT blocked_name = 'HTBiz user' FROM public.user_blocks
        WHERE blocked_id = 'c1000000-0000-0000-0000-000000000001'),
  'blocking twice keeps one row and stores the public display name');

SELECT test_ok(NOT EXISTS (
  SELECT 1 FROM public.user_blocks WHERE blocked_name LIKE '%@%'),
  'a stored block name is never an email address');

DO $$
BEGIN
  PERFORM public.block_user('a1000000-0000-0000-0000-00000000000a');
  RAISE EXCEPTION 'FAIL  a user blocked themselves';
EXCEPTION WHEN check_violation THEN
  RAISE NOTICE 'PASS  a user cannot block themselves';
END $$;

DO $$
BEGIN
  PERFORM public.block_user('a1000000-0000-0000-0000-0000000000ff');
  RAISE EXCEPTION 'FAIL  a missing user was blocked';
EXCEPTION WHEN foreign_key_violation THEN
  RAISE NOTICE 'PASS  blocking needs an existing user';
END $$;

DO $$
BEGIN
  INSERT INTO public.user_blocks (blocker_id, blocked_id, blocked_name)
  VALUES ('a1000000-0000-0000-0000-00000000000a',
          'a1000000-0000-0000-0000-000000000003', 'x');
  RAISE EXCEPTION 'FAIL  a client inserted a block directly';
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'PASS  a client cannot insert a block directly';
END $$;

SELECT test_login('a1000000-0000-0000-0000-000000000003');
SELECT test_ok(
  (SELECT count(*) = 0 FROM public.user_blocks)
  AND EXISTS (SELECT 1 FROM public.reviews
               WHERE id = 'b2200000-0000-0000-0000-000000000002'),
  'another user neither sees the blocks nor loses the review');
RESET ROLE;

SELECT test_logout();
SET ROLE anon;
SELECT test_ok(EXISTS (
  SELECT 1 FROM public.reviews WHERE id = 'b2200000-0000-0000-0000-000000000002'),
  'anon still reads reviews through the block-aware policy');
RESET ROLE;

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-00000000000a');
SELECT public.unblock_user('a1000000-0000-0000-0000-000000000005');
SELECT test_ok(
  EXISTS (SELECT 1 FROM public.reviews
           WHERE id = 'b2200000-0000-0000-0000-000000000002')
  AND (SELECT count(*) = 2 FROM public.user_blocks),
  'unblocking shows the reviews again');

SELECT test_login('a1000000-0000-0000-0000-00000000000b');
SELECT public.submit_report('review', 'b2200000-0000-0000-0000-000000000004', 'spam');
SELECT public.block_user('a1000000-0000-0000-0000-000000000003');
SELECT test_login('a1000000-0000-0000-0000-000000000003');
SELECT public.block_user('a1000000-0000-0000-0000-00000000000b');
SELECT public.submit_report('review', 'b2200000-0000-0000-0000-000000000002', 'spam');

SELECT test_login('a1000000-0000-0000-0000-00000000000b');
SELECT public.admin_resolve_report(
  (SELECT id FROM public.reports
    WHERE reporter_id = 'a1000000-0000-0000-0000-00000000000b'),
  'dismiss', 'leaving-1');
SELECT public.admin_resolve_report(
  (SELECT id FROM public.reports
    WHERE reporter_id = 'a1000000-0000-0000-0000-000000000003'
      AND target_id = 'b2200000-0000-0000-0000-000000000002'),
  'dismiss', 'leaving-2');
RESET ROLE;
SELECT test_logout();

DELETE FROM auth.users WHERE id = 'a1000000-0000-0000-0000-00000000000b';

SELECT test_ok(NOT EXISTS (
  SELECT 1 FROM public.reports
   WHERE reporter_id = 'a1000000-0000-0000-0000-00000000000b'),
  'deleting an account removes the reports it sent');
SELECT test_ok(NOT EXISTS (
  SELECT 1 FROM public.user_blocks
   WHERE blocker_id = 'a1000000-0000-0000-0000-00000000000b'
      OR blocked_id = 'a1000000-0000-0000-0000-00000000000b'),
  'deleting an account removes its blocks in both directions');
SELECT test_ok(
  (SELECT count(*) = 2 AND bool_and(admin_id IS NULL)
     FROM public.moderation_actions WHERE note IN ('leaving-1', 'leaving-2'))
  AND (SELECT report_id IS NULL FROM public.moderation_actions
        WHERE note = 'leaving-1'),
  'the moderation log keeps the actions of a deleted admin without the account');
SELECT test_ok(
  (SELECT resolved_by IS NULL AND status = 'dismissed' FROM public.reports
    WHERE reporter_id = 'a1000000-0000-0000-0000-000000000003'
      AND target_id = 'b2200000-0000-0000-0000-000000000002'),
  'a report resolved by a deleted admin stays resolved without the account');

SET ROLE authenticated;
SELECT test_login('a1000000-0000-0000-0000-000000000004');
SELECT test_ok(
  (SELECT count(*) = 1 FROM public.save_review(
     'b0000000-0000-0000-0000-000000000001', 4, 'Solid')),
  'a user in good standing still creates a review');

DO $$
DECLARE
  affected INTEGER;
BEGIN
  UPDATE public.reviews SET comment = 'hijacked'
   WHERE id = 'b2200000-0000-0000-0000-000000000002';
  GET DIAGNOSTICS affected = ROW_COUNT;
  PERFORM test_ok(affected = 0, 'a stranger still cannot update a review');
END;
$$;

SELECT test_login('a1000000-0000-0000-0000-000000000001');
DO $$
BEGIN
  PERFORM public.save_review('b0000000-0000-0000-0000-000000000001', 5);
  RAISE EXCEPTION 'FAIL  an owner reviewed their own business';
EXCEPTION WHEN SQLSTATE 'HT001' THEN
  RAISE NOTICE 'PASS  an owner still cannot review their own business';
END $$;

UPDATE public.businesses SET verification_status = 'verified', rating = 1
 WHERE id = 'b0000000-0000-0000-0000-000000000001';
SELECT test_ok(
  (SELECT verification_status = 'pending' AND rating > 1 FROM public.businesses
    WHERE id = 'b0000000-0000-0000-0000-000000000001'),
  'an owner still cannot verify their business or rewrite its rating');
RESET ROLE;

SELECT test_logout();
SET ROLE anon;
SELECT test_ok(
  (SELECT count(*) > 0 FROM public.businesses)
  AND (SELECT count(*) > 0 FROM public.business_images)
  AND (SELECT count(*) >= 0 FROM storage.objects),
  'anon still reads businesses, photos and storage objects');
RESET ROLE;

SELECT test_ok(NOT EXISTS (
  SELECT 1
    FROM public.businesses b
    LEFT JOIN public.reviews r ON r.business_id = b.id AND r.hidden_at IS NULL
   GROUP BY b.id
  HAVING b.total_reviews <> count(r.id)
      OR abs(b.rating - coalesce(avg(r.rating), 0)) > 0.0001
), 'every business aggregate matches its visible reviews');

SELECT 'ALL MODERATION ASSERTIONS PASSED' AS result;
