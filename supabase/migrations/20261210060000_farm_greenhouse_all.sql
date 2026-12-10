-- 농장 개편: 공용 밭(0~53번 칸, 한 사람 6칸)과 사원마다 유리 온실 한 채(18칸).
-- 온실 칸 번호는 1000 + 사번 * 32 + 자리(0~17). 물은 누구나, 심고 거두는 건 주인만.
-- 사번 9999번까지 온실이 생기도록 칸 번호 범위를 넓혔습니다.
-- 이전 농장 SQL을 돌렸든 안 돌렸든 이 파일 하나만 돌리면 됩니다. 여러 번 돌려도 괜찮아요.
create table if not exists public.farm_plots (
  idx int primary key,
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  who text not null check (char_length(who) between 1 and 12),
  s smallint not null default 1 check (s in (1, 2)),
  u timestamptz,
  created_at timestamptz not null default now()
);
alter table public.farm_plots enable row level security;

-- 새 지도에 없는 자리(54~999번)에 남은 칸만 비웁니다. 지금 심어 둔 공용 밭과 온실은 그대로 둡니다.
delete from public.farm_plots where idx between 54 and 999;
alter table public.farm_plots drop constraint if exists farm_plots_idx_check;
alter table public.farm_plots add constraint farm_plots_idx_check
  check ((idx between 0 and 53) or (idx between 1032 and 320999 and (idx - 1000) % 32 < 18));

create or replace function public.farm_count() returns int
language sql stable security definer set search_path = public as $$
  select count(*)::int from public.farm_plots where user_id = auth.uid() and idx < 1000;
$$;

create or replace function public.farm_my_no() returns int
language sql stable security definer set search_path = public as $$
  select emp_no from public.employees where user_id = auth.uid() limit 1;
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
  with check (
    user_id = (select auth.uid()) and s = 1 and u is null
    and (
      (idx < 1000 and public.farm_count() < 6)
      or (idx >= 1000 and (idx - 1000) / 32 = public.farm_my_no())
    )
  );
create policy "farm harvest own" on public.farm_plots for delete to authenticated
  using (user_id = (select auth.uid()) or public.is_admin());

grant select, insert, delete on public.farm_plots to authenticated;
revoke all on function public.farm_water(int, numeric) from public, anon;
revoke all on function public.farm_count() from public, anon;
revoke all on function public.farm_my_no() from public, anon;
grant execute on function public.farm_water(int, numeric) to authenticated;
grant execute on function public.farm_count() to authenticated;
grant execute on function public.farm_my_no() to authenticated;
