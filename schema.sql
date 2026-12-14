-- Supabase > SQL Editor > New query > pegar todo > Run

create table if not exists drivers (
  id uuid primary key default auth.uid(),
  name text not null,
  phone text not null,
  car text not null,
  plate text not null,
  color text not null,
  created_at timestamptz default now()
);

create table if not exists requests (
  id uuid primary key default gen_random_uuid(),
  passenger_id uuid not null default auth.uid(),
  route text not null check (route in ('bq-ba','ba-bq')),
  addr text not null,
  dest text not null,
  when_at timestamptz not null,
  seats int not null check (seats between 1 and 4),
  price int not null,
  name text not null,
  status text not null default 'open' check (status in ('open','accepted')),
  driver_id uuid references drivers(id),
  created_at timestamptz default now(),
  check ((seats=1 and price=23000) or (seats=2 and price=45000) or (seats=3 and price=68000) or (seats=4 and price=90000))
);

create table if not exists contacts (
  request_id uuid primary key references requests(id) on delete cascade,
  phone text not null
);

alter table drivers  enable row level security;
alter table requests enable row level security;
alter table contacts enable row level security;

-- Permisos de uso de las tablas (esto era lo que faltaba)
grant usage on schema public to authenticated;
grant select, insert, update on public.drivers to authenticated;
grant select, insert, delete on public.requests to authenticated;
grant select, insert on public.contacts to authenticated;

-- Conductores: cada uno ve y edita sus datos; el pasajero ve los del conductor que aceptó su viaje
drop policy if exists "driver ve lo suyo" on drivers;
create policy "driver ve lo suyo" on drivers for select using (
  id = auth.uid() or exists (select 1 from requests r where r.driver_id = drivers.id and r.passenger_id = auth.uid()));
drop policy if exists "driver crea lo suyo" on drivers;
create policy "driver crea lo suyo" on drivers for insert with check (id = auth.uid());
drop policy if exists "driver edita lo suyo" on drivers;
create policy "driver edita lo suyo" on drivers for update using (id = auth.uid()) with check (id = auth.uid());

-- Solicitudes: todos ven las abiertas; cada quien ve las suyas
drop policy if exists "ver solicitudes" on requests;
create policy "ver solicitudes" on requests for select using (
  status = 'open' or passenger_id = auth.uid() or driver_id = auth.uid());
drop policy if exists "crear solicitud" on requests;
create policy "crear solicitud" on requests for insert with check (
  passenger_id = auth.uid() and status = 'open' and driver_id is null);
drop policy if exists "cancelar solicitud" on requests;
create policy "cancelar solicitud" on requests for delete using (passenger_id = auth.uid());

-- WhatsApp del pasajero: solo lo ve el pasajero y el conductor que aceptó
drop policy if exists "ver contacto" on contacts;
create policy "ver contacto" on contacts for select using (
  exists (select 1 from requests r where r.id = contacts.request_id and (r.passenger_id = auth.uid() or r.driver_id = auth.uid())));
drop policy if exists "crear contacto" on contacts;
create policy "crear contacto" on contacts for insert with check (
  exists (select 1 from requests r where r.id = contacts.request_id and r.passenger_id = auth.uid()));

-- Aceptar un pasajero (solo conductores registrados, y solo si sigue abierta)
create or replace function accept_request(rid uuid) returns boolean
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if not exists (select 1 from drivers where id = auth.uid()) then return false; end if;
  update requests set status='accepted', driver_id=auth.uid()
    where id = rid and status='open';
  get diagnostics n = row_count;
  return n > 0;
end $$;
revoke all on function accept_request(uuid) from public, anon;
grant execute on function accept_request(uuid) to authenticated;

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
