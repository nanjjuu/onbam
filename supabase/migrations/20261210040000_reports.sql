-- 설정 화면의 "버그 제보 및 건의". 누구나 보낼 수 있고, 읽고 지우는 건 관리자만 합니다.
-- Supabase SQL Editor에 통째로 붙여 넣고 한 번 실행하면 됩니다. 여러 번 돌려도 괜찮습니다.
create table if not exists public.reports (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  who text not null check (char_length(who) between 1 and 12),
  kind text not null default 'bug' check (kind in ('bug','idea')),
  body text not null check (char_length(body) between 1 and 1000),
  created_at timestamptz not null default now()
);
alter table public.reports enable row level security;

drop policy if exists "reports read admin" on public.reports;
drop policy if exists "reports insert own" on public.reports;
drop policy if exists "reports delete admin" on public.reports;
create policy "reports read admin" on public.reports for select to authenticated using (public.is_admin() or user_id = (select auth.uid()));
create policy "reports insert own" on public.reports for insert to authenticated with check (user_id = (select auth.uid()));
create policy "reports delete admin" on public.reports for delete to authenticated using (public.is_admin());
grant select, insert, delete on public.reports to authenticated;

notify pgrst, 'reload schema';
