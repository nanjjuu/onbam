-- 4F 사무실 게시판(스레드 + 답글)과 탐사 메모.
-- Supabase SQL Editor에 통째로 붙여 넣고 한 번 실행하면 됩니다. 여러 번 돌려도 괜찮습니다.

-- 1) 게시판: parent 가 비어 있으면 스레드, 채워져 있으면 그 스레드의 답글
create table if not exists public.board (
  id bigint generated always as identity primary key,
  parent bigint references public.board(id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  who text not null check (char_length(who) between 1 and 12),
  title text check (title is null or char_length(title) between 1 and 40),
  body text not null check (char_length(body) between 1 and 1000),
  created_at timestamptz not null default now(),
  updated_at timestamptz
);
create index if not exists board_parent on public.board (parent);
alter table public.board enable row level security;

drop policy if exists "board read" on public.board;
drop policy if exists "board insert own" on public.board;
drop policy if exists "board update own" on public.board;
drop policy if exists "board delete own" on public.board;
create policy "board read" on public.board for select to authenticated using (true);
create policy "board insert own" on public.board for insert to authenticated with check (user_id = (select auth.uid()));
-- 고치는 건 글쓴이만
create policy "board update own" on public.board for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
-- 지우는 건 글쓴이와 관리자. 스레드를 지우면 답글도 같이 지워집니다.
create policy "board delete own" on public.board for delete to authenticated using (user_id = (select auth.uid()) or public.is_admin());
grant select, insert, update, delete on public.board to authenticated;

-- 2) 탐사 메모: 층(map)마다 누구나 한 줄씩
create table if not exists public.map_memos (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  map text not null check (char_length(map) between 1 and 12),
  who text not null check (char_length(who) between 1 and 12),
  body text not null check (char_length(body) between 1 and 60),
  created_at timestamptz not null default now()
);
create index if not exists map_memos_map on public.map_memos (map);
alter table public.map_memos enable row level security;

drop policy if exists "map_memos read" on public.map_memos;
drop policy if exists "map_memos insert own" on public.map_memos;
drop policy if exists "map_memos delete own" on public.map_memos;
create policy "map_memos read" on public.map_memos for select to authenticated using (true);
create policy "map_memos insert own" on public.map_memos for insert to authenticated with check (user_id = (select auth.uid()));
create policy "map_memos delete own" on public.map_memos for delete to authenticated using (user_id = (select auth.uid()) or public.is_admin());
grant select, insert, delete on public.map_memos to authenticated;
