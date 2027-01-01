RESET ROLE;
SELECT set_config('request.jwt.claims', '', false);

INSERT INTO auth.users (id, email, created_at) VALUES
  ('a1000000-0000-0000-0000-000000000001', 'mod-owner@htbiz.test',     now() - interval '90 days'),
  ('a1000000-0000-0000-0000-000000000002', 'mod-author@htbiz.test',    now() - interval '90 days'),
  ('a1000000-0000-0000-0000-000000000003', 'mod-old1@htbiz.test',      now() - interval '30 days'),
  ('a1000000-0000-0000-0000-000000000004', 'mod-old2@htbiz.test',      now() - interval '30 days'),
  ('a1000000-0000-0000-0000-000000000005', 'mod-old3@htbiz.test',      now() - interval '30 days'),
  ('a1000000-0000-0000-0000-000000000006', 'mod-old4@htbiz.test',      now() - interval '30 days'),
  ('a1000000-0000-0000-0000-000000000007', 'mod-fresh@htbiz.test',     now() - interval '1 day'),
  ('a1000000-0000-0000-0000-000000000008', 'mod-admin@htbiz.test',     now() - interval '90 days'),
  ('a1000000-0000-0000-0000-000000000009', 'mod-busy@htbiz.test',      now() - interval '30 days'),
  ('a1000000-0000-0000-0000-00000000000a', 'mod-blocker@htbiz.test',   now() - interval '30 days'),
  ('a1000000-0000-0000-0000-00000000000b', 'mod-leaving@htbiz.test',   now() - interval '30 days'),
  ('a1000000-0000-0000-0000-00000000000c', 'mod-noprofile@htbiz.test', now() - interval '30 days')
ON CONFLICT DO NOTHING;

INSERT INTO auth.users (id, email, created_at)
SELECT ('c1000000-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid,
       'target-' || n || '@htbiz.test', now() - interval '30 days'
  FROM generate_series(1, 21) AS n
ON CONFLICT DO NOTHING;

INSERT INTO public.profiles (id, email, full_name, role) VALUES
  ('a1000000-0000-0000-0000-000000000001', 'mod-owner@htbiz.test',   'Mona Owner',  'business_owner'),
  ('a1000000-0000-0000-0000-000000000002', 'mod-author@htbiz.test',  'Wally Writer', 'client'),
  ('a1000000-0000-0000-0000-000000000003', 'mod-old1@htbiz.test',    'Olga One',    'client'),
  ('a1000000-0000-0000-0000-000000000004', 'mod-old2@htbiz.test',    'Otto Two',    'client'),
  ('a1000000-0000-0000-0000-000000000005', 'mod-old3@htbiz.test',    'Oscar Three', 'client'),
  ('a1000000-0000-0000-0000-000000000006', 'mod-old4@htbiz.test',    'Opal Four',   'client'),
  ('a1000000-0000-0000-0000-000000000007', 'mod-fresh@htbiz.test',   'Fred Fresh',  'client'),
  ('a1000000-0000-0000-0000-000000000008', 'mod-admin@htbiz.test',   'Ada Admin',   'client'),
  ('a1000000-0000-0000-0000-000000000009', 'mod-busy@htbiz.test',    'Bea Busy',    'client'),
  ('a1000000-0000-0000-0000-00000000000a', 'mod-blocker@htbiz.test', 'Bob Blocker', 'client'),
  ('a1000000-0000-0000-0000-00000000000b', 'mod-leaving@htbiz.test', 'Lea Leaving', 'client')
ON CONFLICT DO NOTHING;

INSERT INTO public.businesses (id, name, category, address, owner_id) VALUES
  ('b0000000-0000-0000-0000-000000000001', 'Mache Moderation', 'Shop',
   'Petion-Ville', 'a1000000-0000-0000-0000-000000000001'),
  ('b0000000-0000-0000-0000-000000000002', 'Boutik Suspect', 'Shop',
   'Delmas 75', 'a1000000-0000-0000-0000-000000000001')
ON CONFLICT DO NOTHING;

INSERT INTO public.business_images (id, business_id, image_url) VALUES
  ('b1100000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000001',
   'https://example.test/mache.jpg')
ON CONFLICT DO NOTHING;

INSERT INTO public.reviews (id, business_id, user_id, rating, comment, is_anonymous) VALUES
  ('b2200000-0000-0000-0000-000000000001', 'b0000000-0000-0000-0000-000000000001',
   'a1000000-0000-0000-0000-000000000002', 1, 'Terrible scam', false),
  ('b2200000-0000-0000-0000-000000000002', 'b0000000-0000-0000-0000-000000000001',
   'a1000000-0000-0000-0000-000000000005', 5, 'Great market', false),
  ('b2200000-0000-0000-0000-000000000003', 'b0000000-0000-0000-0000-000000000002',
   'a1000000-0000-0000-0000-000000000002', 2, 'Rude words here', false),
  ('b2200000-0000-0000-0000-000000000004', 'b0000000-0000-0000-0000-000000000002',
   'a1000000-0000-0000-0000-000000000006', 4, 'Quiet visit', true)
ON CONFLICT DO NOTHING;

INSERT INTO public.admins (user_id, note) VALUES
  ('a1000000-0000-0000-0000-000000000008', 'moderation test'),
  ('a1000000-0000-0000-0000-00000000000b', 'moderation test, deleted later')
ON CONFLICT DO NOTHING;
