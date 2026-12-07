-- Fondo de dueños: una misma línea puede llevar pesos y dólares (PR "Fondo de dueños como Retiros de caja").
-- Si la línea tiene las dos monedas: monto = pesos (moneda '$') y dolares = los dólares.
-- Si tiene una sola, se sigue usando monto + moneda como siempre y dolares queda vacío.
alter table public.movimientos add column if not exists dolares numeric;
notify pgrst, 'reload schema';
