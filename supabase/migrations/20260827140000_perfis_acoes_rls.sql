-- Row Level Security para perfis, acoes e acoes_historico.
-- Papeis de supervisao (conselho, justica_tecnico, coordenacao) enxergam todas as secretarias;
-- operador enxerga e edita apenas a propria secretaria; coordenacao tem controle total.

create or replace function public.papel_atual()
returns text
language sql
security definer
stable
set search_path = public
as $$
  select papel from perfis where id = auth.uid();
$$;

create or replace function public.secretaria_atual()
returns text
language sql
security definer
stable
set search_path = public
as $$
  select secretaria from perfis where id = auth.uid();
$$;

-- perfis --------------------------------------------------------------

alter table perfis enable row level security;

create policy "perfis_select_propria_ou_coordenacao"
on perfis for select
using (id = auth.uid() or public.papel_atual() = 'coordenacao');

create policy "perfis_insert_propria_ou_coordenacao"
on perfis for insert
with check (id = auth.uid() or public.papel_atual() = 'coordenacao');

create policy "perfis_update_propria_ou_coordenacao"
on perfis for update
using (id = auth.uid() or public.papel_atual() = 'coordenacao')
with check (id = auth.uid() or public.papel_atual() = 'coordenacao');

create policy "perfis_delete_coordenacao"
on perfis for delete
using (public.papel_atual() = 'coordenacao');

-- acoes ---------------------------------------------------------------

alter table acoes enable row level security;

create policy "acoes_select_secretaria_ou_supervisao"
on acoes for select
using (
  secretaria = public.secretaria_atual()
  or public.papel_atual() in ('conselho', 'justica_tecnico', 'coordenacao')
);

create policy "acoes_insert_operador_ou_coordenacao"
on acoes for insert
with check (
  (public.papel_atual() = 'operador' and secretaria = public.secretaria_atual())
  or public.papel_atual() = 'coordenacao'
);

create policy "acoes_update_operador_ou_coordenacao"
on acoes for update
using (
  (public.papel_atual() = 'operador' and secretaria = public.secretaria_atual())
  or public.papel_atual() = 'coordenacao'
)
with check (
  (public.papel_atual() = 'operador' and secretaria = public.secretaria_atual())
  or public.papel_atual() = 'coordenacao'
);

create policy "acoes_delete_coordenacao"
on acoes for delete
using (public.papel_atual() = 'coordenacao');

-- acoes_historico -------------------------------------------------------
-- Trilha de auditoria: sem policies de update/delete, ou seja, imutavel
-- para todos os papeis (exceto service_role, que ignora RLS).

alter table acoes_historico enable row level security;

create policy "acoes_historico_select_visivel"
on acoes_historico for select
using (
  exists (
    select 1 from acoes a
    where a.id = acoes_historico.acao_id
      and (
        a.secretaria = public.secretaria_atual()
        or public.papel_atual() in ('conselho', 'justica_tecnico', 'coordenacao')
      )
  )
);

create policy "acoes_historico_insert_por_editor"
on acoes_historico for insert
with check (
  alterado_por = auth.uid()
  and exists (
    select 1 from acoes a
    where a.id = acoes_historico.acao_id
      and (
        (public.papel_atual() = 'operador' and a.secretaria = public.secretaria_atual())
        or public.papel_atual() = 'coordenacao'
      )
  )
);
