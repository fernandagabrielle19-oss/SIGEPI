-- Tabela de usuários gerenciada pelo Supabase Auth; esta tabela guarda o perfil
create table perfis (
  id uuid primary key references auth.users(id),
  nome text not null,
  secretaria text not null,
  papel text not null check (papel in ('operador','conselho','justica_tecnico','convidado','coordenacao')),
  criado_em timestamptz default now()
);

create table acoes (
  id uuid primary key default gen_random_uuid(),
  titulo text not null,
  secretaria text not null,
  eixo text not null check (eixo in ('saude','nutricao','cuidados','aprendizagem','protecao')),
  status text not null check (status in ('planejada','andamento','concluida','atrasada')),
  ano_alvo int not null check (ano_alvo between 2026 and 2036),
  responsavel text,
  detalhamento text,
  criado_por uuid references perfis(id),
  atualizado_por uuid references perfis(id),
  criado_em timestamptz default now(),
  atualizado_em timestamptz default now()
);

-- trilha de auditoria simples (exigida pela Seção 7 da especificação — LGPD)
create table acoes_historico (
  id uuid primary key default gen_random_uuid(),
  acao_id uuid references acoes(id),
  alterado_por uuid references perfis(id),
  alteracao jsonb not null,
  alterado_em timestamptz default now()
);
