-- 관리자실 "내용 고치기"에서 저장하는 표.
-- key 하나가 목록 하나(아이템, 크리처, 탐사 층 …)이고, value에 고친 내용이 통째로 들어갑니다.
-- 누구나 읽을 수 있고(입사 화면에서도 부서 목록이 필요함), 쓰기는 관리자만 됩니다.
create table if not exists public.content (
  key text primary key,
  value jsonb not null,
  updated_by uuid references auth.users on delete set null,
  updated_at timestamptz not null default now()
);
alter table public.content enable row level security;

drop policy if exists "content read" on public.content;
drop policy if exists "content insert admin" on public.content;
drop policy if exists "content update admin" on public.content;
drop policy if exists "content delete admin" on public.content;
create policy "content read" on public.content for select to anon, authenticated using (true);
create policy "content insert admin" on public.content for insert to authenticated with check (public.is_admin());
create policy "content update admin" on public.content for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "content delete admin" on public.content for delete to authenticated using (public.is_admin());

grant select on public.content to anon, authenticated;
grant insert, update, delete on public.content to authenticated;
