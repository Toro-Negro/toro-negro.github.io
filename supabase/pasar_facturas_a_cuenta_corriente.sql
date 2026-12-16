-- Pase de las facturas que hoy están como renglones "• ..." en las Notas de Pagos a la tabla comprobantesProveedor (16/12/2026).
-- Correr DESPUÉS de cuenta_corriente_proveedores.sql y solo con el OK de Facundo.
-- 23 proveedores, 132 renglones; en todos la suma da igual al monto de la línea (revisado 16/12/2026).
-- Quedan afuera BPS (aportes, no son facturas) y Rodolfo García (conformes con formas de pago).
create table if not exists public.pagos_backup_20261216 as select * from public.pagos;

begin;
create temp table cc_pase on commit drop as
with r as (
  select p.id, p.proveedor, coalesce(nullif(p.moneda,''),'$') moneda, p.monto, trim(substr(trim(x),2)) r
  from pagos p, regexp_split_to_table(p.notas, E'\n') x
  where p.estado <> 'Pagado' and coalesce(p.tipo,'') <> 'Personal' and trim(x) like '•%'
    and p.id not in ('bps-11-2026','conforme-rodolfo-garcia-1')
), s as (
  select *, string_to_array(r, ' · ') seg from r
), c as (
  select id, proveedor, moneda, monto, r,
    seg[1] s1,
    seg[array_length(seg,1)] sl,
    (select string_agg(z, ' · ') from unnest(seg[2:array_length(seg,1)-1]) z) mid
  from s
), d as (
  select *,
    substring(sl from '(-?)\s*(?:US)?\$') neg,
    replace(replace(substring(sl from '\$\s*([0-9\.]+(?:,[0-9]+)?)'), '.', ''), ',', '.')::numeric imp,
    nullif(trim(substring(sl from '\$\s*[0-9\.]+(?:,[0-9]+)?\s*(.*)$')), '') resto,
    substring(s1 from ' del (\d{2}/\d{2}(?:/\d{4})?)') fdel,
    substring(mid from 'vence (\d{2}/\d{2}/\d{4})') fv,
    substring(mid from '^(\d{2}/\d{2}/\d{4})$') fsola,
    substring(s1 from '\(([^)]*)\)') paren,
    nullif(trim(regexp_replace(regexp_replace(s1, ' del \d{2}/\d{2}(/\d{4})?', ''), '\s*\([^)]*\)', '', 'g')), '') num0,
    nullif(trim(regexp_replace(coalesce(mid,''), '(^|\s*·\s*)vence \d{2}/\d{2}/\d{4}|^\d{2}/\d{2}/\d{4}$', '', 'g')), '') midresto
  from c
), e as (
  select id, proveedor, moneda, monto, r,
    case when neg = '-' or num0 ~* '^NC\M' then 'Nota de crédito' else 'Factura' end tipo,
    num0 numero,
    to_date(case when fdel ~ '^\d{2}/\d{2}$' then fdel || '/2026' else fdel end, 'DD/MM/YYYY') fecha,
    to_date(coalesce(fv, fsola), 'DD/MM/YYYY') vence,
    imp,
    nullif(concat_ws(' · ', paren, midresto, resto), '') notas
  from d
)

select id, proveedor, moneda, tipo, numero, coalesce(fecha, vence) fecha, case when tipo = 'Factura' then coalesce(vence, fecha) end vence, imp monto, notas, r from e;

update public.pagos set automatico = true where id in (select distinct id from cc_pase);

insert into public."comprobantesProveedor" (proveedor, tipo, numero, fecha, vence, monto, moneda, "pagoId", notas, "cargadoPor")
select proveedor, tipo, numero, fecha, vence, monto, moneda, id, notas, 'Pase desde Notas 16/12/2026' from cc_pase;

-- saca los renglones "• ..." de las Notas (ahora salen de la tabla); el resto del texto queda
update public.pagos p set notas = coalesce((select string_agg(x, E'\n' order by n) from regexp_split_to_table(p.notas, E'\n') with ordinality t(x, n) where trim(x) not like '•%'), '')
 where id in (select distinct id from cc_pase);
commit;
