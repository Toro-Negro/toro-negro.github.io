-- Casilla "Mensaje al proveedor" en Pagos a proveedores para cargar en el sistema (02/01/2027)
-- Para marcar que, después de pagar, ya se le mandó al proveedor el comprobante y el detalle de las facturas pagadas.
-- La puede tildar cualquiera que vea Pagos; queda registrado quién la tildó y a qué hora.
-- Los pagos con fecha de pago anterior al 26/12/2026 arrancan como enviados ("Antes del registro"), así la lista empieza limpia.
-- Se puede volver a correr sin romper nada.

alter table public.pagos add column if not exists "mensajeProveedor" boolean not null default false;
alter table public.pagos add column if not exists "mensajeProveedorPor" text;
alter table public.pagos add column if not exists "mensajeProveedorEn" timestamptz;

update public.pagos set "mensajeProveedor" = true, "mensajeProveedorPor" = 'Antes del registro', "mensajeProveedorEn" = now()
  where estado = 'Pagado' and not "mensajeProveedor" and "mensajeProveedorPor" is null and ("fechaPago" is null or "fechaPago" < '2026-12-26');

-- Solo cambia la casilla. Alcanza con ver Pagos.
create or replace function public.marcar_mensaje_proveedor(pid text, valor boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if coalesce(public.nivel('pagos'), 0) < 1 then raise exception 'Sin permiso para Pagos'; end if;
  update pagos set "mensajeProveedor" = valor,
    "mensajeProveedorPor" = case when valor then (select nombre from perfiles where id = auth.uid()) else 'Desmarcado' end,
    "mensajeProveedorEn" = case when valor then now() end
  where id = pid and estado = 'Pagado';
end $$;
revoke all on function public.marcar_mensaje_proveedor(text, boolean) from public, anon;
grant execute on function public.marcar_mensaje_proveedor(text, boolean) to authenticated;
