-- Asociar retiros a empleados (jornales pagados por afuera, 10/12/2026)
-- Agrega a Retiros de caja ("cajaFuerte") y a Fondo de dueños (movimientos) la persona elegida en "Asociar a empleado".
-- Guarda solo el id de la ficha de Personal. Se corre una sola vez en el SQL Editor de Supabase. No toca ningún dato cargado.
alter table public."cajaFuerte" add column if not exists "empleadoId" text;
alter table public.movimientos add column if not exists "empleadoId" text;
notify pgrst, 'reload schema';
