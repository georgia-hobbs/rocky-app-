-- Run once, then explicitly promote your own existing member below.
alter table public.members add column if not exists is_admin boolean not null default false;
-- Replace YOUR_EMAIL with your own existing login email before running:
update public.members set is_admin = true
where user_id in (select id from auth.users where lower(email)=lower('YOUR_EMAIL'));
-- Existing authenticated grants remain SELECT only.
