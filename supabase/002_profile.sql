create table if not exists public.rocky_profile (
 id integer primary key check (id=1),
 details jsonb not null default '{}'::jsonb
);
alter table public.rocky_profile enable row level security;
revoke all on public.rocky_profile from anon, authenticated;
grant select, insert, update on public.rocky_profile to authenticated;
drop policy if exists profile_read on public.rocky_profile;
create policy profile_read on public.rocky_profile for select to authenticated using (public.is_rocky_member());
drop policy if exists profile_insert on public.rocky_profile;
create policy profile_insert on public.rocky_profile for insert to authenticated with check (public.is_rocky_member());
drop policy if exists profile_update on public.rocky_profile;
create policy profile_update on public.rocky_profile for update to authenticated using (public.is_rocky_member()) with check (public.is_rocky_member());
insert into public.rocky_profile(id,details) values (1,'{"name":"Rocky","breed":"Golden Retriever"}') on conflict(id) do nothing;
