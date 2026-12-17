-- Registro de pagos a proveedores (17/12/2026)
-- 1) Datos del pago: referencia de la transferencia y comprobante (foto o PDF, opcional).
-- 2) Casilla "Cargado en el sistema" que tilda Tamara (o quien vea Pagos), con quién y cuándo.
-- 3) Lugar privado en Storage para los comprobantes: lo ven los que ven Pagos; suben los que cargan Pagos.
-- Los pagos ya hechos hasta hoy arrancan como cargados, así la lista empieza limpia.

alter table public.pagos add column if not exists referencia text;
alter table public.pagos add column if not exists "comprobanteArchivo" text;
alter table public.pagos add column if not exists "cargadoSistema" boolean not null default false;
alter table public.pagos add column if not exists "cargadoSistemaPor" text;
alter table public.pagos add column if not exists "cargadoSistemaEn" timestamptz;

update public.pagos set "cargadoSistema" = true, "cargadoSistemaPor" = 'Antes del registro', "cargadoSistemaEn" = now()
  where estado = 'Pagado' and not "cargadoSistema";

-- Solo cambia la casilla. Alcanza con ver Pagos (Tamara tiene "ver").
create or replace function public.marcar_cargado_sistema(pid text, valor boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if coalesce(public.nivel('pagos'), 0) < 1 then raise exception 'Sin permiso para Pagos'; end if;
  update pagos set "cargadoSistema" = valor,
    "cargadoSistemaPor" = case when valor then (select nombre from perfiles where id = auth.uid()) end,
    "cargadoSistemaEn" = case when valor then now() end
  where id = pid and estado = 'Pagado';
end $$;
revoke all on function public.marcar_cargado_sistema(text, boolean) from public, anon;
grant execute on function public.marcar_cargado_sistema(text, boolean) to authenticated;

-- Comprobantes de pago (privado)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
  values ('comprobantes-pagos', 'comprobantes-pagos', false, 10485760, array['image/jpeg','image/png','image/webp','image/heic','application/pdf'])
  on conflict (id) do nothing;

drop policy if exists cp_sel on storage.objects; drop policy if exists cp_ins on storage.objects; drop policy if exists cp_del on storage.objects;
create policy cp_sel on storage.objects for select to authenticated using (bucket_id = 'comprobantes-pagos' and coalesce(public.nivel('pagos'), 0) >= 1);
create policy cp_ins on storage.objects for insert to authenticated with check (bucket_id = 'comprobantes-pagos' and coalesce(public.nivel('pagos'), 0) >= 2);
create policy cp_del on storage.objects for delete to authenticated using (bucket_id = 'comprobantes-pagos' and coalesce(public.nivel('pagos'), 0) >= 3);
