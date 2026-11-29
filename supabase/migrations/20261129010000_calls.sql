-- 家族からの呼びかけ（Ver.2.0：A-09 今すぐ呼ぶ／A-08 予定を前倒しで呼ぶ。11/29）
-- 家族のスマホで押すと、本人の常設画面（父の部屋・居間）で、予定のお知らせと同じ黄色い画面＋鳩の音＋読み上げを出す。
-- 「知らせ」（messages）とは分ける：知らせの一覧や鳩月報の「知らせの数」に呼びかけが混ざらないように。
create table public.calls (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null default private.my_household() references public.households (id) on delete cascade,
  from_person_id uuid references public.people (id) on delete set null,      -- 誰が呼んだか（家族。なくてもよい）
  schedule_id uuid references public.schedules (id) on delete cascade,       -- A-08：前倒しで呼んだ予定（A-09 は null）
  on_date date,                                                               -- A-08：その予定の日（日本時間）
  show_until timestamptz not null default now() + interval '3 minutes',      -- 画面に出しておく時間（本人は何も押さなくてよい）
  created_by uuid default auth.uid() references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  check (show_until <= created_at + interval '30 minutes'),
  check ((schedule_id is null) = (on_date is null))
);
create index on public.calls (household_id, show_until);
alter table public.calls enable row level security;

-- 見る：同じ家の端末なら誰でも（父の部屋・居間の端末が呼びかけを受け取るため）
create policy calls_read on public.calls for select to authenticated
  using (household_id = (select private.my_household()));
-- 呼ぶ：家族だけ。消す・書き換えるはなし（3分で自然に消える）
create policy calls_family_insert on public.calls for insert to authenticated
  with check (
    household_id = (select private.my_household()) and (select private.my_role()) = 'family'
    and (schedule_id is null or exists (select 1 from public.schedules s where s.id = schedule_id and s.household_id = (select private.my_household())))
    and (from_person_id is null or exists (select 1 from public.people p where p.id = from_person_id and p.household_id = (select private.my_household())))
  );

alter publication supabase_realtime add table public.calls;
