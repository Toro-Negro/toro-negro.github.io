create table if not exists public."diasLibres" (
  id text primary key,
  "personaId" text references public.personal(id) on delete set null,
  empleado text not null,
  tipo text not null default 'Horas',
  cantidad numeric not null,
  fecha date not null default current_date,
  "diasTrabajados" text,
  "paraCuando" text,
  estado text not null default 'Pendiente',
  "fechaTomado" date,
  "deId" text,
  actualizado timestamptz default now()
);

alter table public."diasLibres" enable row level security;

grant select, insert, update, delete on public."diasLibres" to authenticated;

create policy p_sel on public."diasLibres" for select to authenticated using (public.nivel('libres') >= 1);

create policy p_ins on public."diasLibres" for insert to authenticated with check (public.nivel('libres') >= 2);

create policy p_upd on public."diasLibres" for update to authenticated using (public.nivel('libres') >= 3);

create policy p_del on public."diasLibres" for delete to authenticated using (public.nivel('libres') >= 3);

alter publication supabase_realtime add table public."diasLibres";

drop policy if exists p_sel on public.personal;

create policy p_sel on public.personal for select to authenticated using (greatest(public.nivel('personal'), public.nivel('adelantos'), public.nivel('libres')) >= 1);
