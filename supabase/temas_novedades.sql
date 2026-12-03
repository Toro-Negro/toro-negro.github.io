-- Novedades de los temas internos (03/12/2026)
-- Cada tema puede tener muchas novedades. Una novedad guardada NO se edita ni se borra (solo agregar).
-- Quién la puso, la fecha y la hora las pone la base (no se pueden falsear desde la app).
-- Si se borra el tema, se borran sus novedades.
create table if not exists public."temasNovedades" (
  id text primary key default gen_random_uuid()::text,
  tema text not null references public.temas(id) on delete cascade,
  texto text not null check (length(btrim(texto)) > 0),
  autor text,
  "autorId" uuid,
  creado timestamptz not null default now(),
  actualizado timestamptz default now()
);
create index if not exists "temasNovedades_tema_idx" on public."temasNovedades" (tema, creado);

create or replace function public.tema_novedad_autor() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new."autorId" := auth.uid();
  new.autor := coalesce((select nombre from public.perfiles where id = auth.uid()), '');
  new.creado := now();
  new.actualizado := now();
  return new;
end $$;
drop trigger if exists tema_novedad_autor on public."temasNovedades";
create trigger tema_novedad_autor before insert on public."temasNovedades"
  for each row execute function public.tema_novedad_autor();

alter table public."temasNovedades" enable row level security;
revoke all on public."temasNovedades" from authenticated;
grant select, insert on public."temasNovedades" to authenticated;
drop policy if exists p_sel on public."temasNovedades"; drop policy if exists p_ins on public."temasNovedades";
create policy p_sel on public."temasNovedades" for select to authenticated using (public.nivel('temas') >= 1);
create policy p_ins on public."temasNovedades" for insert to authenticated with check (public.nivel('temas') >= 2);
do $$ begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'temasNovedades') then
    alter publication supabase_realtime add table public."temasNovedades";
  end if;
end $$;
