# Arquitetura de comunicação Pulse

Status: arquitetura aprovada para implementação incremental.
Comercialização: BOTH. Compartilhamento: CONTROLLED.

## Princípios
1. Produtos independentes, interoperáveis e implantáveis separadamente.
2. Pulse Core é autoridade de identidade, organizações, memberships, autorização, concessões de compartilhamento e auditoria.
3. Pulse Connect intermedeia APIs, webhooks e eventos versionados.
4. Cada produto é dono dos seus dados. Nenhum produto consulta tabelas internas de outro.
5. Compartilhamento negado por padrão; exige concessão explícita com escopo, finalidade, validade e revogação.
6. Tenant é resolvido no servidor a partir da identidade autenticada; nunca confiar em tenant_id enviado no body ou header pelo cliente.
7. Ações sensíveis exigem autorização atual e, conforme política, aprovação humana.
8. ADA permanece independente e só integra por API e contrato explícitos.

## Topologia lógica
Web/Mobile/Admin -> API Gateway -> Pulse Core -> Pulse Connect -> APIs e eventos dos produtos.
Produtos: Pulse Food, ERP, CRM, Commerce, RH e Seller AI.
Pulse Decision Engine consome apenas dados autorizados e produz diagnósticos.
Pulse Automations executa ações autorizadas, com aprovação quando necessário.
Pulse Verify fornece sinais e controles de verificação; não substitui autorização do Core.

## Responsabilidades
### Pulse Core
Organizações, usuários, equipes, memberships, RBAC/ABAC, sharing grants, catálogo de produtos, instalações, entitlements e auditoria.

### Pulse Connect
Gateway e roteamento, credenciais de conectores, webhooks, Event Bus, Outbox, Inbox, retries, DLQ, validação de contratos e filtragem de eventos conforme grants. Não é bypass de autorização.

### Produtos
Mantêm seus modelos de domínio, banco/schema e APIs. Publicam fatos de domínio após commit. Não acessam diretamente dados internos de outros produtos.

### Decision Engine e Automations
Decision Engine mantém projeções analíticas rastreáveis apenas dos dados autorizados. Automations usa identidade de serviço própria, revalida autorização antes da ação e registra auditoria.

## API versus eventos
REST síncrono para consultas e comandos que exigem resposta imediata. Eventos assíncronos para fatos já ocorridos. Comando não é evento: inventory.reserve é comando; inventory.reserved é fato emitido após commit.

## Padrões de API
Base path /api/v1; HTTPS; JSON; OpenAPI 3.1; datas RFC 3339 UTC; paginação por cursor; Idempotency-Key em operações mutáveis; X-Correlation-ID para rastreio; erros Problem Details RFC 9457.
Endpoints de referência do Core: GET /api/v1/me, GET /api/v1/organizations, GET /api/v1/organizations/{orgId}/members, GET e POST /api/v1/organizations/{orgId}/sharing-grants, POST /api/v1/sharing-grants/{grantId}/revoke, GET /api/v1/organizations/{orgId}/product-installations.
Connect: POST /api/v1/events (interno), GET /api/v1/event-subscriptions, POST /api/v1/webhooks/{connectorId}/deliveries e GET /api/v1/deliveries/{deliveryId}.
Produtos expõem endpoints sob seu domínio, como /api/v1/food/orders e /api/v1/erp/purchases.

## Identidade e autenticação
Usuário: Firebase Auth autentica; gateway valida assinatura, issuer, audience, expiração e política de revogação; Core mapeia firebase_uid para pulse_user_id e valida membership ativo na organização selecionada. Firebase autentica, mas não concede autorização de domínio.
Serviço: OAuth 2.0 Client Credentials com JWT assinado, audience específica e TTL curto; mTLS interno quando suportado. Identidade separada por serviço e ambiente. Segredos em Secret Manager/KMS, com rotação. Nunca reutilizar token de usuário como credencial de serviço.

## Compartilhamento CONTROLLED
Cada sharing grant registra organização proprietária, produto de origem, consumidor, recursos/escopos, finalidade, campos permitidos/mascarados, criador, aprovador, validade, estado e política de retenção.
Sem grant ativo: negar. Grant pertence à organização, mas usuário/serviço também precisa de permissão. A revogação bloqueia novas leituras e entregas; cópias analíticas seguem política de retenção/expurgo. Aplicar minimização, finalidade e base legal da LGPD. Conexões externas exigem autorização específica.

## Multi-tenancy
Modelo inicial: PostgreSQL compartilhado, com schema por domínio ou tabelas com tenant_id. Separar bancos quando risco, escala ou exigência justificar.
Todas as tabelas de organização têm tenant_id obrigatório. Ativar RLS em todas as tabelas multi-tenant. A role de runtime não pode ser owner, superuser nem BYPASSRLS. FORCE ROW LEVEL SECURITY só deve ser usado quando funções SECURITY DEFINER utilizarem uma role dedicada com BYPASSRLS controlado e EXECUTE restrito; a migração inicial evita FORCE para manter helpers seguros sem essa role privilegiada. O backend define tenant context dentro da transação; usar SET LOCAL para evitar vazamento em pool. Conta da aplicação não pode ser superuser nem BYPASSRLS. Ausência de contexto deve negar acesso. Foreign keys compostas devem incluir tenant quando aplicável. Caches, arquivos, filas, exports e backups também respeitam tenant. Testes negativos de acesso cruzado são obrigatórios.
Exemplo conceitual:
ALTER TABLE food_orders ENABLE ROW LEVEL SECURITY;
-- Não ativar FORCE nesta primeira implementação: o runtime não é owner,
-- e funções SECURITY DEFINER com ownership controlado precisam consultar
-- tabelas auxiliares sem recursão de RLS.
CREATE POLICY food_orders_tenant ON food_orders USING (tenant_id = current_setting('app.tenant_id', true)::uuid) WITH CHECK (tenant_id = current_setting('app.tenant_id', true)::uuid);
Executar SET LOCAL app.tenant_id somente pelo backend, na mesma transação. A role proprietária das tabelas/funções deve ser separada da role de runtime.

## Eventos e confiabilidade
Usar envelope compatível com CloudEvents 1.0, acrescido de tenantid, correlationid, causationid, producer e schemaVersion. Tipo exemplo: com.pulse.food.product.cost_changed.v1.
Entrega at-least-once; consumidor deduplica por event.id. Ordem somente por chave/agregado quando configurada; não presumir ordem global.
Outbox: gravar alteração de domínio e evento na mesma transação; worker publica pendências; consumidor registra event.id na Inbox e aplica efeito na mesma transação. Retry exponencial com jitter; falha permanente vai para DLQ e alerta. Nunca publicar antes do commit.
Fase inicial: Redis Streams como transporte, com Outbox/Inbox no PostgreSQL. Redis não é fonte da verdade. Manter interface EventBus para futura avaliação de NATS JetStream/Kafka quando volume e requisitos justificarem.

## Observabilidade
Propagar correlation_id, producer, consumer, tenant pseudonimizado, actor/service e duração. Medir latência, atraso, retries, DLQ, rejeições de autorização e falhas por produto. Não registrar tokens, segredos nem payloads sensíveis completos.

## Estrutura alvo
apps/pulse-web, apps/pulse-admin
services/pulse-core, pulse-connect, pulse-decision-engine, pulse-automations, pulse-verify e serviços por produto
packages/contracts/events, packages/contracts/openapi, packages/auth, authorization, tenant-context, event-bus, observability, database e shared-types
infra/docker, infra/postgres, infra/redis, infra/firebase
Esta é estrutura alvo, não afirma que os diretórios ou serviços já estejam implementados. Migrar gradualmente após inventário e testes.

## Sequência
1. Contratos versionados e validação CI.
2. Core: organizações, membership, RBAC e sharing grants.
3. Tenant context, RLS e testes negativos.
4. Connect: Outbox/Inbox, Redis Streams, retry e DLQ.
5. Integrar um produto piloto por API/eventos.
6. Decision Engine consome apenas dados autorizados.
7. Automations com aprovação humana.
8. Expandir após métricas, testes e revisão de segurança.

## Critérios de aceite
Tenant A não lê nem altera dados de B; ausência de grant bloqueia acesso cross-product; revogação bloqueia novos acessos; eventos duplicados não duplicam efeitos; Outbox impede perda entre commit e publicação; consumidor indisponível não bloqueia transação de origem; contrato inválido é rejeitado; ações sensíveis exigem autorização e aprovação aplicável.

Este documento registra arquitetura, não comprova serviços implantados. Cada etapa exige código, migrações, testes e revisão humana.
