-- Plata en cuenta (27/12/2026): saldo del banco, lo que entra (OCA, etc.) y lo que sale, por fecha.
-- tipo: 'Saldo' (lo que hay en la cuenta ese día, sacado de la captura del banco),
--       'Entra' (cobros de OCA u otras entradas) o 'Sale' (pagos que salen de la cuenta).
-- origen: 'OCA', 'Captura' o 'A mano'. Se puede volver a correr sin romper nada.
create table if not exists public."plataCuenta" (
  id text primary key,
  tipo text not null check (tipo in ('Saldo','Entra','Sale')),
  fecha date not null default current_date,
  monto numeric not null,
  moneda text not null default '$' check (moneda in ('$','US$')),
  cuenta text,
  concepto text,
  origen text not null default 'A mano',
  "pagoId" text,
  notas text,
  actualizado timestamptz default now()
);

alter table public."plataCuenta" enable row level security;

grant select, insert, update, delete on public."plataCuenta" to authenticated;

drop policy if exists p_sel on public."plataCuenta";
drop policy if exists p_ins on public."plataCuenta";
drop policy if exists p_upd on public."plataCuenta";
drop policy if exists p_del on public."plataCuenta";
create policy p_sel on public."plataCuenta" for select to authenticated using (public.nivel('cuenta') >= 1);
create policy p_ins on public."plataCuenta" for insert to authenticated with check (public.nivel('cuenta') >= 2);
create policy p_upd on public."plataCuenta" for update to authenticated using (public.nivel('cuenta') >= 3);
create policy p_del on public."plataCuenta" for delete to authenticated using (public.nivel('cuenta') >= 3);

do $$ begin
  alter publication supabase_realtime add table public."plataCuenta";
exception when duplicate_object then null;
end $$;
