-- 서버 전체 채팅. 로그인한 사원은 모두 읽고 쓸 수 있고, 지우는 건 본인과 관리자만 됩니다.
create table if not exists public.chat (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  who text not null check (char_length(who) between 1 and 12),
  body text not null check (char_length(body) between 1 and 300),
  created_at timestamptz not null default now()
);
create index if not exists chat_created_at on public.chat (created_at desc);
alter table public.chat enable row level security;

drop policy if exists "chat read" on public.chat;
drop policy if exists "chat insert own" on public.chat;
drop policy if exists "chat delete own" on public.chat;
create policy "chat read" on public.chat for select to authenticated using (true);
create policy "chat insert own" on public.chat for insert to authenticated with check (user_id = (select auth.uid()));
create policy "chat delete own" on public.chat for delete to authenticated using (user_id = (select auth.uid()) or public.is_admin());

grant select, insert, delete on public.chat to authenticated;
