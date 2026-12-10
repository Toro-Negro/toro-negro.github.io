-- Liquidaciones de las bajas (pestaña Bajas, 02/12/2026)
-- Una fila por persona dada de baja (id = id de la persona). Solo la ve quien tiene Personal y la casilla privada de Sueldos.
-- Si sale de Retiros de caja o del Fondo de dueños, la app crea la salida/egreso y guarda su id en "movId"/"movCol".
create table if not exists public.liquidaciones (
  id text primary key references public.personal(id) on delete cascade,
  estado text not null default 'Pendiente' check (estado in ('Pendiente','Pagada')),
  "fechaPago" date,
  monto numeric,
  origen text,
  notas text,
  "movId" text,
  "movCol" text,
  "cargadoPor" text,
  "reciboFirmado" boolean not null default false,
  "fechaFirma" date,
  actualizado timestamptz default now()
);
alter table public.liquidaciones add column if not exists "reciboFirmado" boolean not null default false;
alter table public.liquidaciones add column if not exists "fechaFirma" date;
alter table public.liquidaciones enable row level security;
grant select, insert, update, delete on public.liquidaciones to authenticated;
drop policy if exists p_sel on public.liquidaciones; drop policy if exists p_ins on public.liquidaciones;
drop policy if exists p_upd on public.liquidaciones; drop policy if exists p_del on public.liquidaciones;
create policy p_sel on public.liquidaciones for select to authenticated using (public.nivel('personal') >= 1 and public.privado('sueldos'));
create policy p_ins on public.liquidaciones for insert to authenticated with check (public.nivel('personal') >= 2 and public.privado('sueldos'));
create policy p_upd on public.liquidaciones for update to authenticated using (public.nivel('personal') >= 3 and public.privado('sueldos')) with check (public.nivel('personal') >= 3 and public.privado('sueldos'));
create policy p_del on public.liquidaciones for delete to authenticated using (public.nivel('personal') >= 3 and public.privado('sueldos'));
do $$ begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'liquidaciones') then
    alter publication supabase_realtime add table public.liquidaciones;
  end if;
end $$;
