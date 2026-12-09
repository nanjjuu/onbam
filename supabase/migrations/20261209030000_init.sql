-- 온밤 사내망: 사원, 저장, 공유 문서고, 포스트잇, 관리자
-- 모든 표는 RLS로 잠그고, 로그인한 사원(authenticated)에게만 필요한 만큼 엽니다.

create table if not exists public.employees (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  emp_no integer generated always as identity,
  name text not null check (char_length(name) between 1 and 12),
  team text, rank text, motto text, hair text, cloth text,
  snap jsonb not null default '{}'::jsonb,
  seen_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

create table if not exists public.saves (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  data jsonb not null,
  updated_at timestamptz not null default now()
);

create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.doc_fills (
  creature_id text not null,
  field text not null check (field in ('a','b','c')),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  who text not null,
  created_at timestamptz not null default now(),
  primary key (creature_id, field)
);

create table if not exists public.notes (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  who text not null,
  body text not null check (char_length(body) between 1 and 60),
  created_at timestamptz not null default now()
);

create table if not exists public.grants (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.employees(user_id) on delete cascade,
  kind text not null check (kind in ('zz','hp','ero','sp','rank')),
  amount integer not null,
  memo text,
  applied_at timestamptz,
  created_by uuid default auth.uid(),
  created_at timestamptz not null default now()
);

create table if not exists public.notices (
  id bigint generated always as identity primary key,
  body text not null check (char_length(body) between 1 and 200),
  created_by uuid default auth.uid(),
  created_at timestamptz not null default now()
);

-- 관리자 여부. 정책 안에서 admins 표를 직접 읽으면 정책이 서로 물리므로 함수로 뺍니다.
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.admins where user_id = (select auth.uid()));
$$;

-- 맨 처음 입사한 사원이 관리자가 됩니다.
create or replace function public.first_admin() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.admins) then
    insert into public.admins (user_id) values (new.user_id);
  end if;
  return new;
end $$;
drop trigger if exists employees_first_admin on public.employees;
create trigger employees_first_admin after insert on public.employees
  for each row execute function public.first_admin();

alter table public.employees enable row level security;
alter table public.saves enable row level security;
alter table public.admins enable row level security;
alter table public.doc_fills enable row level security;
alter table public.notes enable row level security;
alter table public.grants enable row level security;
alter table public.notices enable row level security;

create policy "employees read" on public.employees for select to authenticated using (true);
create policy "employees insert own" on public.employees for insert to authenticated with check (user_id = (select auth.uid()));
create policy "employees update own" on public.employees for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "employees delete admin" on public.employees for delete to authenticated using (public.is_admin());

create policy "saves read own" on public.saves for select to authenticated using (user_id = (select auth.uid()) or public.is_admin());
create policy "saves insert own" on public.saves for insert to authenticated with check (user_id = (select auth.uid()));
create policy "saves update own" on public.saves for update to authenticated using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "saves delete own" on public.saves for delete to authenticated using (user_id = (select auth.uid()) or public.is_admin());

create policy "admins read" on public.admins for select to authenticated using (user_id = (select auth.uid()) or public.is_admin());
create policy "admins insert" on public.admins for insert to authenticated with check (public.is_admin());
create policy "admins delete" on public.admins for delete to authenticated using (public.is_admin() and user_id <> (select auth.uid()));

create policy "doc_fills read" on public.doc_fills for select to authenticated using (true);
create policy "doc_fills insert own" on public.doc_fills for insert to authenticated with check (user_id = (select auth.uid()));
create policy "doc_fills delete admin" on public.doc_fills for delete to authenticated using (public.is_admin());

create policy "notes read" on public.notes for select to authenticated using (true);
create policy "notes insert own" on public.notes for insert to authenticated with check (user_id = (select auth.uid()));
create policy "notes delete own" on public.notes for delete to authenticated using (user_id = (select auth.uid()) or public.is_admin());

create policy "grants read" on public.grants for select to authenticated using (user_id = (select auth.uid()) or public.is_admin());
create policy "grants insert admin" on public.grants for insert to authenticated with check (public.is_admin());
create policy "grants update own" on public.grants for update to authenticated using (user_id = (select auth.uid()) or public.is_admin()) with check (user_id = (select auth.uid()) or public.is_admin());
create policy "grants delete admin" on public.grants for delete to authenticated using (public.is_admin());

create policy "notices read" on public.notices for select to authenticated using (true);
create policy "notices insert admin" on public.notices for insert to authenticated with check (public.is_admin());
create policy "notices delete admin" on public.notices for delete to authenticated using (public.is_admin());

grant usage on schema public to authenticated;
grant select, insert, update, delete on public.employees, public.saves, public.doc_fills, public.notes, public.notices to authenticated;
grant select, insert, delete on public.admins to authenticated;
grant select, insert, delete on public.grants to authenticated;
grant update (applied_at) on public.grants to authenticated;
grant execute on function public.is_admin() to authenticated;
revoke execute on function public.first_admin() from public, anon, authenticated;
