# Plano de testes de segurança — Pulse Core

Casos de aceite para executar em ambiente PostgreSQL. Ainda não foram executados nesta entrega.

## Preparação
Criar usuários U1/U2, organizações A/B, memberships distintos, roles owner/admin/member e grants ativo, expirado e revogado. Executar com a role real de runtime, nunca como owner/superuser.

## Isolamento
1. Contexto app.user_id=U1 e app.tenant_id=A: consultas tenant-scoped retornam apenas A.
2. Filtrar manualmente tenant_id=B: RLS continua impedindo leitura de B.
3. Inserir/atualizar com tenant_id=B em contexto A: deve falhar.
4. Sem app.tenant_id: nenhuma linha tenant-scoped pode ser lida ou alterada.
5. Reutilizar conexão do pool após transação A: o contexto não pode vazar.

## Identidade e RBAC
1. Usuário suspenso não autoriza operações.
2. Membro ativo lê apenas conforme permissões.
3. Member não cria sharing grants nem gerencia membros.
4. Admin executa somente permissões concedidas.
5. Owner pode administrar organização e grants.
6. Usuário A não enumera memberships de B.

## Compartilhamento CONTROLLED
1. Sem grant: negar leitura cross-product.
2. Grant ativo, válido e com scope correto: permitir somente recurso/campos autorizados.
3. Grant expirado ou revogado: negar.
4. Consumidor diferente: negar.
5. Revogação bloqueia novas consultas e entregas.
6. Grant nunca permite cruzar tenant.

## Auditoria
1. Registrar concessão, leitura sensível, exportação, revogação e ações administrativas.
2. Runtime comum não altera nem exclui audit logs.
3. Registrar actor, ação, recurso, outcome, tenant e correlation_id.
4. Nenhum token, senha ou segredo em metadata.

## Concorrência e atomicidade
1. Duas criações com o mesmo slug: somente uma organização.
2. Falha durante bootstrap reverte organização, roles, membership e auditoria.
3. Convites concorrentes não duplicam membership.

## Bloqueio de release
Não promover para produção antes de executar os testes com o runtime DB role real, validar ownership das funções SECURITY DEFINER, testar RLS, concorrência e grants no PostgreSQL gerenciado.
