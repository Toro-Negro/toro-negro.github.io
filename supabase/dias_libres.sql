-- Horas extra y días libres (pestaña nueva, 17/12/2026)
-- Horas o días que se le dan a alguien del personal en vez de pagarlos, para que se los tome después.
-- Una fila por entrega. Si se toma una parte, la app la parte en dos: lo tomado queda "Tomado" y el resto sigue "Pendiente"
-- (la fila nueva guarda en "deId" de qué entrega salió).
-- Permiso propio "libres" en perfiles.permisos.secciones (ver / cargar / editar). Admin ve todo.
create table if not exists public."diasLibres" (
  id text primary key,
  "personaId" text references public.personal(id) on delete set null,
  empleado text not null,
  tipo text not null default 'Horas' check (tipo in ('Horas','Días')),
  cantidad numeric not null check (cantidad > 0),
  fecha date not null default current_date,
  "diasTrabajados" text,
  "paraCuando" text,
  estado text not null default 'Pendiente' check (estado in ('Pendiente','Tomado')),
  "fechaTomado" date,
  "deId" text,
  actualizado timestamptz default now()
);
create index if not exists "diasLibres_persona_idx" on public."diasLibres" ("personaId", fecha);

alter table public."diasLibres" enable row level security;
grant select, insert, update, delete on public."diasLibres" to authenticated;
drop policy if exists p_sel on public."diasLibres"; drop policy if exists p_ins on public."diasLibres";
drop policy if exists p_upd on public."diasLibres"; drop policy if exists p_del on public."diasLibres";
create policy p_sel on public."diasLibres" for select to authenticated using (public.nivel('libres') >= 1);
create policy p_ins on public."diasLibres" for insert to authenticated with check (public.nivel('libres') >= 2);
create policy p_upd on public."diasLibres" for update to authenticated using (public.nivel('libres') >= 3) with check (public.nivel('libres') >= 3);
create policy p_del on public."diasLibres" for delete to authenticated using (public.nivel('libres') >= 3);
do $$ begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'diasLibres') then
    alter publication supabase_realtime add table public."diasLibres";
  end if;
end $$;

-- los nombres del personal los ve también quien tiene este permiso (para elegir la persona)
drop policy if exists p_sel on public.personal;
create policy p_sel on public.personal for select to authenticated using (greatest(public.nivel('personal'), public.nivel('adelantos'), public.nivel('libres')) >= 1);
