-- ARREGLO TOTAL. Supabase > SQL Editor > New query.
-- Pega TODO (no selecciones solo un pedazo) y toca Run.

grant usage on schema public to anon, authenticated;

grant select, insert, update, delete on public.drivers  to authenticated;
grant select, insert, update, delete on public.requests to authenticated;
grant select, insert, update, delete on public.contacts to authenticated;

alter table public.drivers  enable row level security;
alter table public.requests enable row level security;
alter table public.contacts enable row level security;

notify pgrst, 'reload schema';

-- Esto muestra los permisos que quedaron. Deben salir filas con "authenticated".
select table_name, grantee, privilege_type
from information_schema.role_table_grants
where table_schema = 'public' and table_name in ('drivers','requests','contacts')
order by table_name, grantee, privilege_type;
