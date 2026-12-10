-- Run in Supabase SQL Editor. Create users in Authentication first or afterwards.
create table if not exists public.members (
 user_id uuid primary key references auth.users(id) on delete cascade,
 display_name text not null
);
create table if not exists public.activities (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null default auth.uid() references auth.users(id),
 kind text not null check (kind in ('Wee','Poo','Food','Water','Nap','Overnight sleep','Training','Walk','Socialisation','Alone time','Weight','Health','Note')),
 started_at timestamptz not null default now(),
 ended_at timestamptz,
 amount numeric check (amount >= 0),
 details text not null default '',
 created_at timestamptz not null default now(),
 check (ended_at is null or ended_at >= started_at)
);
alter table public.members enable row level security;
alter table public.activities enable row level security;
create or replace function public.is_rocky_member() returns boolean language sql stable security definer set search_path = '' as $$ select exists(select 1 from public.members where user_id = auth.uid()) $$;
revoke all on function public.is_rocky_member() from public;
grant execute on function public.is_rocky_member() to authenticated;
drop policy if exists member_read on public.members;
create policy member_read on public.members for select to authenticated using (public.is_rocky_member());
drop policy if exists activity_read on public.activities;
create policy activity_read on public.activities for select to authenticated using (public.is_rocky_member());
drop policy if exists activity_insert on public.activities;
create policy activity_insert on public.activities for insert to authenticated with check (public.is_rocky_member() and user_id = auth.uid());
drop policy if exists activity_update on public.activities;
create policy activity_update on public.activities for update to authenticated using (public.is_rocky_member()) with check (public.is_rocky_member());
drop policy if exists activity_delete on public.activities;
create policy activity_delete on public.activities for delete to authenticated using (public.is_rocky_member());
revoke all on public.members, public.activities from anon;
revoke all on public.members from authenticated;
grant select on public.members to authenticated;
revoke all on public.activities from authenticated;
grant select, insert, delete on public.activities to authenticated;
grant update(kind,started_at,ended_at,amount,details) on public.activities to authenticated;
do $$ begin
 if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='activities') then
 alter publication supabase_realtime add table public.activities;
 end if;
end $$;
-- After creating users, add each explicitly using their actual email:
-- insert into public.members(user_id,display_name)
-- select id,'Georgia' from auth.users where email='YOUR_EMAIL'
-- on conflict(user_id) do update set display_name=excluded.display_name;
