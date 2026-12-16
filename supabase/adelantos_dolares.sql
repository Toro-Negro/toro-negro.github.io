-- Adelantos en dólares (16/12/2026): se guarda lo entregado en US$ y la cotización usada.
-- "monto" sigue siendo en pesos (lo que se descuenta del sueldo). Los adelantos viejos no se tocan.
alter table public.adelantos add column if not exists dolares numeric, add column if not exists cotizacion numeric;
notify pgrst, 'reload schema';
