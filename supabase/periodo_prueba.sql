-- Período de prueba de 90 días (19/12/2026): decisión Queda / No queda por persona.
-- Los días se cuentan desde personal.alta (fecha de ingreso), que no se toca.
alter table public.personal
  add column if not exists "prueba90" text check ("prueba90" in ('Queda', 'No queda')),
  add column if not exists "prueba90Fecha" date,
  add column if not exists "prueba90Por" text;
