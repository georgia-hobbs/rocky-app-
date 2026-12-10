-- Scoped, revocable shortcut credentials. No service-role key required.
create table if not exists public.rocky_shortcut_tokens (
 user_id uuid primary key references public.members(user_id) on delete cascade,
 token_hash text not null unique
);
alter table public.rocky_shortcut_tokens enable row level security;
revoke all on public.rocky_shortcut_tokens from public, anon, authenticated;
create or replace function public.rocky_shortcut_key(p_revoke boolean default false)
returns text language plpgsql security definer set search_path='' as $$
declare t text;
begin
 if not public.is_rocky_member() then raise exception 'Not approved'; end if;
 delete from public.rocky_shortcut_tokens where user_id=auth.uid();
 if p_revoke then return 'Revoked'; end if;
 t:=replace(gen_random_uuid()::text,'-','')||replace(gen_random_uuid()::text,'-','');
 insert into public.rocky_shortcut_tokens values(auth.uid(),encode(sha256(convert_to(t,'UTF8')),'hex'));
 return t;
end $$;
revoke all on function public.rocky_shortcut_key(boolean) from public,anon,authenticated;
grant execute on function public.rocky_shortcut_key(boolean) to authenticated;
create or replace function public.rocky_shortcut_log(p_token text,p_action text,p_value text default '')
returns jsonb language plpgsql security definer set search_path='' as $$
declare uid uuid; k text; mode text; target uuid; grams numeric; note text:=''; stamp timestamptz;
begin
 if p_token is null or length(p_token)<>64 then raise exception 'Invalid shortcut key'; end if;
 select user_id into uid from public.rocky_shortcut_tokens where token_hash=encode(sha256(convert_to(p_token,'UTF8')),'hex');
 if uid is null then raise exception 'Invalid shortcut key'; end if;
 perform pg_advisory_xact_lock(728491);
 stamp:=clock_timestamp();
 case p_action
 when 'wee' then k:='Wee'; mode:='log';
 when 'poo' then k:='Poo'; mode:='log';
 when 'food' then k:='Food'; mode:='log';
 when 'start_sleep' then
  if p_value not in ('Nap','Overnight sleep') or p_value is null then raise exception 'Choose Nap or Overnight sleep'; end if;
  k:=p_value; mode:='start';
 when 'end_sleep' then k:='Nap'; mode:='stop';
 when 'training' then k:='Training'; mode:=p_value;
 when 'alone' then k:='Alone time'; mode:=p_value;
 when 'walk' then k:='Walk'; mode:=p_value;
 else raise exception 'Unknown action';
 end case;
 if p_action in ('training','alone','walk') and (mode is null or mode not in ('start','stop')) then raise exception 'Choose start or stop'; end if;
 if k in ('Wee','Poo') then
  if p_value is null or p_value not in ('Outside','Indoor accident') then raise exception 'Choose location'; end if;
  note:=p_value;
 elsif k='Food' then
  if p_value is null or p_value !~ '^[0-9]{1,5}(\.[0-9]{1,2})?$' then raise exception 'Invalid grams'; end if;
  grams:=p_value::numeric;
  if grams<=0 then raise exception 'Enter positive grams'; end if;
 end if;
 if mode in ('start','stop') then
  select id into target from public.activities where ended_at is null and (kind=k or (p_action in ('start_sleep','end_sleep') and kind in ('Nap','Overnight sleep'))) order by started_at desc limit 1 for update;
  if mode='stop' then
   if target is null then return jsonb_build_object('message','No active timer'); end if;
   update public.activities set ended_at=greatest(stamp,started_at) where id=target;
   return jsonb_build_object('message','Timer stopped');
  elsif target is not null then return jsonb_build_object('message','Timer already running'); end if;
 end if;
 insert into public.activities(user_id,kind,started_at,amount,details) values(uid,k,stamp,grams,note);
 return jsonb_build_object('message',k||case when mode='start' then ' started' else ' logged' end);
end $$;
revoke all on function public.rocky_shortcut_log(text,text,text) from public,anon,authenticated;
grant execute on function public.rocky_shortcut_log(text,text,text) to anon,authenticated;
