-- Required by the server-only account creation endpoint.
-- No changes to anon or authenticated privileges or RLS policies.
grant select, insert on public.members to service_role;
