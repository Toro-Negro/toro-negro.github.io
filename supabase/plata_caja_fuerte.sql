-- Plata de caja fuerte (16/12/2026): Fondo de dueños y Retiros de caja pasan a un solo saldo.
-- Lo nuevo se guarda en movimientos con cuenta = 'Plata de caja fuerte'.
-- Los movimientos viejos no se tocan: quedan con cuenta vacía (= Fondo de dueños) y los de "cajaFuerte" siguen siendo Retiros de caja.
alter table public.movimientos add column if not exists cuenta text;
notify pgrst, 'reload schema';
