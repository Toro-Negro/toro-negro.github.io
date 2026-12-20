-- Campo género en la ficha de personal (20/12/2026). Combo con Masculino / Femenino.
alter table public.personal
  add column if not exists "genero" text check ("genero" in ('Masculino', 'Femenino'));
