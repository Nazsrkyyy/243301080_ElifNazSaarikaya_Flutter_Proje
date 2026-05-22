-- Konya örnek: 15 kullanıcı (Auth + public.users)
-- Şifre hepsi: Demo123!
-- E-posta: u01@konya-asansor.demo … u15@konya-asansor.demo

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

ALTER TABLE public.users DISABLE TRIGGER tr_users_privileged_guard;

DO $$
DECLARE
  users_data jsonb := '[
    {"n":1,"role":"admin","name":"Ahmet Yılmaz","phone":"5551112233","points":1500},
    {"n":2,"role":"supervisor","name":"Ayşe Demir","phone":"5552223344","points":1200},
    {"n":3,"role":"technician","name":"Mehmet Kaya","phone":"5553334455","points":850},
    {"n":4,"role":"technician","name":"Ali Çelik","phone":"5554445566","points":720},
    {"n":5,"role":"technician","name":"Veli Şahin","phone":"5555556677","points":910},
    {"n":6,"role":"technician","name":"Hasan Yıldız","phone":"5556667788","points":640},
    {"n":7,"role":"technician","name":"Hüseyin Öz","phone":"5557778899","points":530},
    {"n":8,"role":"technician","name":"Burak Can","phone":"5558889900","points":480},
    {"n":9,"role":"technician","name":"Kemal Ak","phone":"5559990011","points":890},
    {"n":10,"role":"technician","name":"Oğuzhan Tekin","phone":"5550001122","points":760},
    {"n":11,"role":"technician","name":"Emre Kurt","phone":"5321112233","points":610},
    {"n":12,"role":"technician","name":"Yunus Arslan","phone":"5322223344","points":940},
    {"n":13,"role":"viewer","name":"Merve Çetin","phone":"5323334455","points":0},
    {"n":14,"role":"viewer","name":"Zeynep Koç","phone":"5324445566","points":0},
    {"n":15,"role":"viewer","name":"Fatih Bulut","phone":"5325556677","points":0}
  ]'::jsonb;
  u jsonb;
  uid uuid;
  email text;
  inst uuid := '00000000-0000-0000-0000-000000000000';
BEGIN
  FOR u IN SELECT * FROM jsonb_array_elements(users_data)
  LOOP
    uid := ('00000000-0000-4000-b001-' || lpad((u->>'n')::text, 12, '0'))::uuid;
    email := 'u' || lpad(u->>'n', 2, '0') || '@konya-asansor.demo';

    DELETE FROM auth.identities WHERE user_id = uid;
    DELETE FROM auth.users WHERE id = uid;
    DELETE FROM public.users WHERE id = uid;

    INSERT INTO auth.users (
      instance_id, id, aud, role, email, encrypted_password,
      email_confirmed_at, confirmation_sent_at, recovery_sent_at,
      email_change_sent_at, last_sign_in_at, raw_app_meta_data, raw_user_meta_data,
      created_at, updated_at, is_super_admin, is_sso_user
    ) VALUES (
      inst, uid, 'authenticated', 'authenticated', email,
      extensions.crypt('Demo123!', extensions.gen_salt('bf')),
      now(), now(), now(), now(), now(),
      '{"provider":"email","providers":["email"]}'::jsonb,
      jsonb_build_object('full_name', u->>'name', 'role', u->>'role'),
      now(), now(), false, false
    );

    INSERT INTO auth.identities (
      provider_id, user_id, identity_data, provider,
      last_sign_in_at, created_at, updated_at
    ) VALUES (
      email, uid,
      jsonb_build_object('sub', uid::text, 'email', email, 'email_verified', true),
      'email', now(), now(), now()
    );

    INSERT INTO public.users (id, role, full_name, phone_number, gamification_points)
    VALUES (
      uid, u->>'role', u->>'name', u->>'phone', (u->>'points')::int
    );
  END LOOP;
END $$;

ALTER TABLE public.users ENABLE TRIGGER tr_users_privileged_guard;
