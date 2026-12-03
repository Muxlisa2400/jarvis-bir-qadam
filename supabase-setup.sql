-- Jarvis uchun obunachilar jadvali va himoya qoidalari.
-- Ishga tushirishdan oldin o'qib chiqing. Jadvalingiz bor bo'lsa, 1-qadamni o'tkazib yuboring
-- yoki mavjud jadval ustiga view yarating (pastdagi izohga qarang).

-- 1) Obunachilar jadvali
create table if not exists public.subscribers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  phone text,
  status text not null default 'sinov',   -- faol | sinov | nofaol
  lat double precision,                    -- faqat foydalanuvchi roziligi bilan
  lon double precision,
  address text,
  updated_at timestamptz not null default now()
);

-- 2) Jarvis'ga kira oladigan adminlar
create table if not exists public.jarvis_admins (email text primary key);
alter table public.jarvis_admins enable row level security;   -- qoidasiz: hech kim to'g'ridan-to'g'ri o'qiy olmaydi
insert into public.jarvis_admins (email) values ('SIZNING_EMAILINGIZ@example.com') on conflict do nothing;

-- 3) Admin ekanini tekshiruvchi funksiya
create or replace function public.is_jarvis_admin() returns boolean
language sql security definer set search_path = public stable
as $$ select exists (select 1 from public.jarvis_admins where email = (auth.jwt() ->> 'email')) $$;
revoke all on function public.is_jarvis_admin() from public;
grant execute on function public.is_jarvis_admin() to authenticated;

-- 4) Faqat adminlar o'qiydi (anon kalit bilan hech narsa ko'rinmaydi)
alter table public.subscribers enable row level security;
drop policy if exists "jarvis adminlari o'qiydi" on public.subscribers;
create policy "jarvis adminlari o'qiydi" on public.subscribers
  for select to authenticated using (public.is_jarvis_admin());

-- Mavjud jadvalingiz boshqa ustun nomlariga ega bo'lsa (masalan, profiles):
-- create view public.jarvis_subscribers with (security_invoker = true) as
--   select id, full_name as name, phone, status, lat, lon, address, updated_at from public.profiles;
-- Keyin Jarvis'da jadval nomi sifatida jarvis_subscribers yozing.
-- Eslatma: joylashuvni faqat foydalanuvchi roziligi bilan yig'ing.
