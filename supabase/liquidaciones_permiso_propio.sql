-- Bajas con permiso propio en Usuarios (sección "bajas"), separado de Personal
drop policy if exists p_sel on public.liquidaciones; drop policy if exists p_ins on public.liquidaciones;
drop policy if exists p_upd on public.liquidaciones; drop policy if exists p_del on public.liquidaciones;
create policy p_sel on public.liquidaciones for select to authenticated using (public.nivel('bajas') >= 1);
create policy p_ins on public.liquidaciones for insert to authenticated with check (public.nivel('bajas') >= 2);
create policy p_upd on public.liquidaciones for update to authenticated using (public.nivel('bajas') >= 2) with check (public.nivel('bajas') >= 2);
create policy p_del on public.liquidaciones for delete to authenticated using (public.nivel('bajas') >= 3);
