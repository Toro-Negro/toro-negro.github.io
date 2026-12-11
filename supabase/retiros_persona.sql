-- Quién recibe en las salidas de Retiros de caja (11/12/2026)
-- Agrega a Retiros de caja ("cajaFuerte") la columna "persona", igual que la que ya tiene Fondo de dueños (movimientos).
-- Se corre una sola vez en el SQL Editor de Supabase. No toca ningún dato cargado.
alter table public."cajaFuerte" add column if not exists persona text;
notify pgrst, 'reload schema';
