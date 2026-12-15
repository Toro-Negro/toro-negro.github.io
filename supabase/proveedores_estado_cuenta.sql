-- Fecha del último estado de cuenta de cada proveedor (15/12/2026)
-- Se usa en Pagos y vencimientos para mostrar un color según la antigüedad:
-- verde hasta 14 días, amarillo de 15 a 30 días, rojo más de 30 días, gris si no tiene fecha.
-- Solo agrega una columna vacía; no cambia ni borra datos.
alter table public.proveedores add column if not exists "estadoCuenta" date;
