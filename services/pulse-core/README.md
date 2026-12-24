# Pulse Core

Primeiro domínio compartilhado da plataforma Pulse.

## Escopo
- Identidade local vinculada a provedor externo (Firebase Auth inicialmente).
- Organizações, memberships, RBAC por organização.
- Product installations, sharing grants e audit logs.
- PostgreSQL Row Level Security e bootstrap transacional de organização.

## Migração
Arquivo: database/migrations/0001_core_identity_and_access.sql

Requisitos:
- PostgreSQL 15+ recomendado.
- Executar migrações com usuário de migração controlado.
- Criar usuário de runtime separado, sem SUPERUSER, sem BYPASSRLS e sem ownership das tabelas.
- Conceder somente privilégios necessários ao schema e às funções aprovadas.
- Não conectar clientes web/mobile diretamente ao PostgreSQL.
- Nunca usar credenciais de migração na aplicação.

## Contexto por requisição
Após validar Firebase ID token, o backend resolve pulse_user_id e membership ativo. Dentro de uma transação, define:
- SET LOCAL app.user_id = '<pulse-user-uuid>';
- SET LOCAL app.tenant_id = '<organization-uuid>';

Os valores são definidos exclusivamente pelo backend autenticado, nunca copiados de headers/body do cliente. A conexão permanece na mesma transação até o fim da operação. O runtime não pode ter acesso SQL direto por usuários finais.

## Bootstrap
1. Validar Firebase token no backend.
2. Após validar o token, chamar core.resolve_external_user('firebase', sub, email, name) para obter pulse_user_id.
3. Iniciar transação e definir app.user_id.
4. Chamar SELECT core.create_organization(name, slug), se a organização ainda não existir.
5. Confirmar transação.

A função cria organização, roles padrão, membership owner e audit record atomicamente. O usuário deve existir e estar ativo antes do bootstrap.

## Papéis
- owner: todas as permissões do catálogo.
- admin: todas, exceto organization.manage.
- member: organization.read.

O backend verifica permission_key; não confiar em nomes de papel no frontend.

## Sharing grants
A concessão é por organização, produto de origem, consumidor, recurso, escopos, finalidade e validade. Sem grant ativo, negar. O serviço de autorização deve verificar também status, janela de validade, escopo e campos permitidos/negados.

## RLS e SECURITY DEFINER
As tabelas têm RLS habilitado. Não usamos FORCE ROW LEVEL SECURITY nesta primeira migração porque as funções SECURITY DEFINER de autorização/bootstrap precisam operar com ownership controlado para evitar recursão das policies. Portanto, é obrigatório que o runtime role não seja dono das tabelas, não seja superuser e não tenha BYPASSRLS. Somente a role proprietária controlada das funções/tabelas pode executar operações privilegiadas. Revogar EXECUTE de PUBLIC e conceder apenas à role do backend.
As funções SECURITY DEFINER usam search_path fixo e devem ser revisadas antes de produção. O backend define GUCs app.user_id e app.tenant_id por transação; esses GUCs são contexto confiável apenas porque credenciais SQL não são expostas a clientes.

## Limitações desta entrega
Esta é a fundação de banco, não um servidor HTTP pronto. Validação Firebase, mapeamento de identidade, endpoints, grants de execução e testes reais ainda precisam ser implementados e executados. Validar o SQL no PostgreSQL gerenciado escolhido antes de produção.


## Grants de runtime (aplicar após criar a role no ambiente)

Substitua `pulse_api` pelo nome real da role de backend. Não conceda privilégios a PUBLIC.

```sql
GRANT USAGE ON SCHEMA core TO pulse_api;
GRANT SELECT ON core.users, core.organizations, core.memberships,
  core.roles, core.permissions, core.role_permissions,
  core.membership_roles, core.product_installations,
  core.sharing_grants, core.audit_logs TO pulse_api;
GRANT EXECUTE ON FUNCTION core.resolve_external_user(text, text, text, text) TO pulse_api;
GRANT EXECUTE ON FUNCTION core.current_user_id() TO pulse_api;
GRANT EXECUTE ON FUNCTION core.current_tenant_id() TO pulse_api;
GRANT EXECUTE ON FUNCTION core.has_org_permission(uuid, text) TO pulse_api;
GRANT EXECUTE ON FUNCTION core.create_organization(text, text) TO pulse_api;
```

Ajustar INSERT/UPDATE por endpoint e política antes de produção; não conceder DELETE genérico. As funções SECURITY DEFINER devem pertencer a uma role proprietária controlada, não login de aplicação. Revisar ownership, search_path e EXECUTE efetivo com `\dp` e `\df+` no PostgreSQL.
