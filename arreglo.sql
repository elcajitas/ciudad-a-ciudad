-- ARCHIVO COMPLETO. Supabase > SQL Editor > New query > pegar todo > Run.
-- Se puede ejecutar varias veces sin problema y no tiene "drop".

create table if not exists public.drivers (
  id uuid primary key default auth.uid(),
  name text not null,
  phone text not null,
  car text not null,
  plate text not null,
  color text not null,
  created_at timestamptz default now()
);

create table if not exists public.requests (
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
  driver_id uuid references public.drivers(id),
  created_at timestamptz default now(),
  check ((seats=1 and price=23000) or (seats=2 and price=45000) or (seats=3 and price=68000) or (seats=4 and price=90000))
);

create table if not exists public.contacts (
  request_id uuid primary key references public.requests(id) on delete cascade,
  phone text not null
);

alter table public.drivers  enable row level security;
alter table public.requests enable row level security;
alter table public.contacts enable row level security;

-- PERMISOS (lo que daba "permission denied")
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.drivers  to authenticated;
grant select, insert, update, delete on public.requests to authenticated;
grant select, insert, update, delete on public.contacts to authenticated;

-- REGLAS DE SEGURIDAD (solo se crean si todavía no existen)
do $$
begin
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='drivers' and policyname='driver ve lo suyo') then
    create policy "driver ve lo suyo" on public.drivers for select using (
      id = auth.uid() or exists (select 1 from public.requests r where r.driver_id = drivers.id and r.passenger_id = auth.uid()));
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='drivers' and policyname='driver crea lo suyo') then
    create policy "driver crea lo suyo" on public.drivers for insert with check (id = auth.uid());
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='drivers' and policyname='driver edita lo suyo') then
    create policy "driver edita lo suyo" on public.drivers for update using (id = auth.uid()) with check (id = auth.uid());
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='requests' and policyname='ver solicitudes') then
    create policy "ver solicitudes" on public.requests for select using (
      status = 'open' or passenger_id = auth.uid() or driver_id = auth.uid());
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='requests' and policyname='crear solicitud') then
    create policy "crear solicitud" on public.requests for insert with check (
      passenger_id = auth.uid() and status = 'open' and driver_id is null);
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='requests' and policyname='cancelar solicitud') then
    create policy "cancelar solicitud" on public.requests for delete using (passenger_id = auth.uid());
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='contacts' and policyname='ver contacto') then
    create policy "ver contacto" on public.contacts for select using (
      exists (select 1 from public.requests r where r.id = contacts.request_id and (r.passenger_id = auth.uid() or r.driver_id = auth.uid())));
  end if;
  if not exists (select 1 from pg_policies where schemaname='public' and tablename='contacts' and policyname='crear contacto') then
    create policy "crear contacto" on public.contacts for insert with check (
      exists (select 1 from public.requests r where r.id = contacts.request_id and r.passenger_id = auth.uid()));
  end if;
end $$;

-- ACEPTAR UN PASAJERO (solo conductores registrados, y solo si sigue abierta)
create or replace function public.accept_request(rid uuid) returns boolean
language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if not exists (select 1 from public.drivers where id = auth.uid()) then return false; end if;
  update public.requests set status='accepted', driver_id=auth.uid()
    where id = rid and status='open';
  get diagnostics n = row_count;
  return n > 0;
end $$;
revoke all on function public.accept_request(uuid) from public, anon;
grant execute on function public.accept_request(uuid) to authenticated;

notify pgrst, 'reload schema';

-- RESULTADO: las dos columnas deben decir true
select
  has_table_privilege('authenticated', 'public.requests', 'INSERT') as puede_insertar,
  has_table_privilege('authenticated', 'public.requests', 'SELECT') as puede_leer,
  (select count(*) from pg_policies where schemaname='public') as reglas_creadas;
