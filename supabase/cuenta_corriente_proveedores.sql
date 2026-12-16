-- Cuenta corriente con proveedores, paso (a) (16/12/2026)
-- Facturas, notas de crédito y entregas a cuenta como registros. Cada comprobante
-- cuelga de una línea de Pagos ("pagoId"): mientras esa línea está pendiente, su monto,
-- vencimiento y concepto los calcula la base sola desde sus comprobantes.
-- Permisos: los mismos que Pagos (decidido por Facundo).

alter table public.pagos add column if not exists automatico boolean not null default false;

create table if not exists public."comprobantesProveedor" (
  id text primary key default gen_random_uuid()::text,
  proveedor text not null,
  tipo text not null default 'Factura' check (tipo in ('Factura', 'Nota de crédito', 'Entrega a cuenta')),
  numero text,
  fecha date,
  vence date,
  monto numeric not null check (monto >= 0),
  moneda text not null default '$',
  "aplicaA" text,
  "pagoId" text references public.pagos(id) on delete set null,
  notas text,
  "cargadoPor" text,
  creado timestamptz default now(),
  actualizado timestamptz default now()
);
create index if not exists comprobantes_prov_pago on public."comprobantesProveedor" ("pagoId");
create index if not exists comprobantes_prov_nombre on public."comprobantesProveedor" (lower(trim(proveedor)));

alter table public."comprobantesProveedor" enable row level security;
grant select, insert, update, delete on public."comprobantesProveedor" to authenticated;
drop policy if exists p_sel on public."comprobantesProveedor"; drop policy if exists p_ins on public."comprobantesProveedor";
drop policy if exists p_upd on public."comprobantesProveedor"; drop policy if exists p_del on public."comprobantesProveedor";
create policy p_sel on public."comprobantesProveedor" for select to authenticated using (public.nivel('pagos') >= 1);
create policy p_ins on public."comprobantesProveedor" for insert to authenticated with check (public.nivel('pagos') >= 2);
create policy p_upd on public."comprobantesProveedor" for update to authenticated using (public.nivel('pagos') >= 3) with check (public.nivel('pagos') >= 3);
create policy p_del on public."comprobantesProveedor" for delete to authenticated using (public.nivel('pagos') >= 3);

-- Recalcula una línea automática pendiente desde sus comprobantes.
-- Monto = facturas - notas de crédito - entregas a cuenta; vence = la primera; concepto "N facturas del dd/mm al dd/mm".
-- Si se queda sin comprobantes y no tiene formas de pago ni notas del tema, se borra.
create or replace function public.cc_recalcular(pid text) returns void
language plpgsql security definer set search_path = public as $$
declare
  l record; nf int; nn int; ne int; tot numeric; v date; d1 date; d2 date; con text;
begin
  if pid is null then return; end if;
  select * into l from pagos where id = pid;
  if not found or not l.automatico or l.estado = 'Pagado' then return; end if;
  select count(*) filter (where tipo = 'Factura'), count(*) filter (where tipo = 'Nota de crédito'), count(*) filter (where tipo = 'Entrega a cuenta'),
         coalesce(sum(case when tipo = 'Factura' then monto else -monto end), 0),
         min(coalesce(vence, fecha)) filter (where tipo = 'Factura'), min(fecha) filter (where tipo = 'Factura'), max(fecha) filter (where tipo = 'Factura')
    into nf, nn, ne, tot, v, d1, d2
    from "comprobantesProveedor" where "pagoId" = pid;
  if nf + nn + ne = 0 then
    if coalesce(jsonb_array_length(case when jsonb_typeof(l.formas) = 'array' then l.formas else '[]'::jsonb end), 0) = 0 and coalesce(trim(l."notasTema"), '') = '' then
      delete from pagos where id = pid;
    else
      update pagos set monto = 0, concepto = 'Sin facturas pendientes', actualizado = now() where id = pid;
    end if;
    return;
  end if;
  con := case when nf = 1 then '1 factura' else nf || ' facturas' end
      || case when d1 is null then '' when d1 = d2 then ' del ' || to_char(d1, 'DD/MM') else ' del ' || to_char(d1, 'DD/MM') || ' al ' || to_char(d2, 'DD/MM') end
      || case when nn = 0 then '' when nn = 1 then ', menos 1 nota de crédito' else ', menos ' || nn || ' notas de crédito' end
      || case when ne = 0 then '' else ', menos entrega a cuenta' end;
  update pagos set monto = greatest(tot, 0), vencimiento = coalesce(v, vencimiento), concepto = con, actualizado = now() where id = pid;
end $$;

-- Antes de guardar un comprobante sin línea: lo cuelga de la línea automática pendiente del proveedor
-- (misma moneda) o crea una nueva.
create or replace function public.cc_antes() returns trigger
language plpgsql security definer set search_path = public as $$
declare pid text;
begin
  new.proveedor := trim(new.proveedor);
  if new.moneda is null or new.moneda = '' then new.moneda := '$'; end if;
  if new."pagoId" is null then
    select id into pid from pagos
      where automatico and estado <> 'Pagado' and lower(trim(proveedor)) = lower(new.proveedor) and coalesce(nullif(moneda, ''), '$') = new.moneda
      order by actualizado nulls last limit 1;
    if pid is null then
      insert into pagos (proveedor, tipo, concepto, monto, moneda, vencimiento, estado, notas, formas, automatico)
        values (new.proveedor, 'Proveedor', 'Facturas', 0, new.moneda, coalesce(new.vence, new.fecha), 'Pendiente', '', '[]'::jsonb, true)
        returning id into pid;
    end if;
    new."pagoId" := pid;
  end if;
  new.actualizado := now();
  return new;
end $$;

create or replace function public.cc_despues() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op in ('UPDATE', 'DELETE') then perform public.cc_recalcular(old."pagoId"); end if;
  if tg_op in ('INSERT', 'UPDATE') and (tg_op = 'INSERT' or new."pagoId" is distinct from old."pagoId") then perform public.cc_recalcular(new."pagoId"); end if;
  return null;
end $$;

drop trigger if exists cc_antes on public."comprobantesProveedor";
create trigger cc_antes before insert or update on public."comprobantesProveedor" for each row execute function public.cc_antes();
drop trigger if exists cc_despues on public."comprobantesProveedor";
create trigger cc_despues after insert or update or delete on public."comprobantesProveedor" for each row execute function public.cc_despues();

do $$ begin
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'comprobantesProveedor') then
    alter publication supabase_realtime add table public."comprobantesProveedor";
  end if;
end $$;
