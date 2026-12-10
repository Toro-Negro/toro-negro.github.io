-- Recibo de liquidación firmado (pestaña Bajas, 10/12/2026)
-- Agrega a public.liquidaciones la casilla "Recibo firmado" y la fecha en que se firmó.
-- Se corre una sola vez en el SQL Editor de Supabase. No toca ningún dato que ya esté cargado.
alter table public.liquidaciones add column if not exists "reciboFirmado" boolean not null default false;
alter table public.liquidaciones add column if not exists "fechaFirma" date;
notify pgrst, 'reload schema';
