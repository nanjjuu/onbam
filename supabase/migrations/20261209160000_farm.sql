-- 모두가 같이 쓰는 밭. 한 사람이 12칸까지 심고, 물은 누구 칸에나 줄 수 있고, 거두는 건 심은 사람만 합니다.
create table if not exists public.farm_plots (
  idx int primary key check (idx between 0 and 239),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  who text not null check (char_length(who) between 1 and 12),
  s smallint not null default 1 check (s in (1, 2)),
  u timestamptz,
  created_at timestamptz not null default now()
);
alter table public.farm_plots enable row level security;

create or replace function public.farm_count() returns int
language sql stable security definer set search_path = public as $$
  select count(*)::int from public.farm_plots where user_id = auth.uid();
$$;

create or replace function public.farm_water(p_idx int, p_hours numeric) returns boolean
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if auth.uid() is null then return false; end if;
  update public.farm_plots set
    s = case when u is not null and u <= now() then s + 1 else s end,
    u = now() + make_interval(secs => (least(greatest(p_hours, 0.1), 48) * 3600)::double precision)
  where idx = p_idx
    and (u is null or u <= now())
    and (case when u is not null and u <= now() then s + 1 else s end) <= 2;
  get diagnostics n = row_count;
  return n > 0;
end $$;

drop policy if exists "farm read" on public.farm_plots;
drop policy if exists "farm plant own" on public.farm_plots;
drop policy if exists "farm harvest own" on public.farm_plots;
create policy "farm read" on public.farm_plots for select to authenticated using (true);
create policy "farm plant own" on public.farm_plots for insert to authenticated
  with check (user_id = (select auth.uid()) and s = 1 and u is null and public.farm_count() < 12);
create policy "farm harvest own" on public.farm_plots for delete to authenticated
  using (user_id = (select auth.uid()) or public.is_admin());

grant select, insert, delete on public.farm_plots to authenticated;
revoke all on function public.farm_water(int, numeric) from public, anon;
revoke all on function public.farm_count() from public, anon;
grant execute on function public.farm_water(int, numeric) to authenticated;
grant execute on function public.farm_count() to authenticated;
