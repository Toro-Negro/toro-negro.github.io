-- Claves temporales para la función subir-comprobante (22/12/2026).
-- Solo se guarda el hash SHA-256 de cada clave y hasta cuándo vale. Sin políticas: nadie la lee desde la app,
-- solo la función (con la service role). Se puede volver a correr sin romper nada.
create table if not exists public."clavesSubida" (hash text primary key, vence timestamptz not null, creado timestamptz not null default now(), nota text);
alter table public."clavesSubida" enable row level security;
revoke all on public."clavesSubida" from anon, authenticated;
grant select on public."clavesSubida" to service_role;
-- La función solo necesita leer y cambiar el comprobante del pago.
grant select (id, estado, "comprobanteArchivo") on public.pagos to service_role;
grant update ("comprobanteArchivo", actualizado) on public.pagos to service_role;
