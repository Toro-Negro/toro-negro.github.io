-- Proveedores (pestaña Proveedores, 03/12/2026)
-- Ficha de cada proveedor con RUT, contacto y cuenta para transferir.
-- Los permisos son los mismos que Pagos y vencimientos: quien ve Pagos ve todos los datos (decidido por Facundo).
create table if not exists public.proveedores (
  id text primary key default gen_random_uuid()::text,
  nombre text not null,
  tipo text,
  rut text,
  "nroCliente" text,
  contacto text,
  telefono text,
  email text,
  banco text,
  cuenta text,
  titular text,
  notas text,
  "cargadoPor" text,
  creado timestamptz default now(),
  actualizado timestamptz default now()
);
create unique index if not exists proveedores_nombre_unico on public.proveedores (lower(trim(nombre)));
alter table public.proveedores enable row level security;
grant select, insert, update, delete on public.proveedores to authenticated;
drop policy if exists p_sel on public.proveedores; drop policy if exists p_ins on public.proveedores;
drop policy if exists p_upd on public.proveedores; drop policy if exists p_del on public.proveedores;
create policy p_sel on public.proveedores for select to authenticated using (public.nivel('pagos') >= 1);
create policy p_ins on public.proveedores for insert to authenticated with check (public.nivel('pagos') >= 2);
create policy p_upd on public.proveedores for update to authenticated using (public.nivel('pagos') >= 3) with check (public.nivel('pagos') >= 3);
create policy p_del on public.proveedores for delete to authenticated using (public.nivel('pagos') >= 3);
do $$ begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'proveedores') then
    alter publication supabase_realtime add table public.proveedores;
  end if;
end $$;
