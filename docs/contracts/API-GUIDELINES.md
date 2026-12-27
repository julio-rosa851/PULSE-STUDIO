# Padrões de API Pulse

## Transporte
HTTPS; REST/JSON em /api/v1; OpenAPI 3.1; datas RFC 3339 UTC; paginação por cursor. Usar Idempotency-Key em operações mutáveis repetíveis e X-Correlation-ID para rastreio.

## Autenticação
Usuário: Firebase ID token validado no gateway; Core resolve pulse_user_id e membership.
Serviço: OAuth2 Client Credentials/JWT assinado, audience específica, TTL curto e mTLS interno quando disponível. Segredos em Secret Manager/KMS.

## Autorização
RBAC + ABAC; verificar organização, membership, escopo, recurso e sharing grant. Negar por padrão. IDs e tenant recebidos do cliente são seletores, nunca prova de autorização. Leitura cross-product exige grant ativo para produto consumidor, proprietário, recurso e finalidade.

## Headers
Authorization: Bearer token
X-Correlation-ID: identificador opaco
Idempotency-Key: chave única para operação mutável
traceparent: W3C Trace Context quando tracing estiver habilitado

## Erros
Problem Details RFC 9457 com type, title, status, detail, instance, code e correlationId. Não revelar se recurso de outro tenant existe.

## Segurança operacional
Rate limit por identidade, tenant e endpoint. Validar schema, tamanho e content type. CORS restritivo; CSRF quando cookies forem usados. Webhooks assinados com timestamp, nonce e proteção anti-replay. Não registrar tokens, segredos ou dados pessoais desnecessários. Nunca confiar em X-Tenant-ID enviado pelo cliente.
