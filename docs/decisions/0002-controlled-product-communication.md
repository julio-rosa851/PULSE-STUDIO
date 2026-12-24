# ADR-0002 — Comunicação integrada e compartilhamento controlado

- Status: Aceita
- Data: 2026-12-24
- Comercialização: BOTH
- Compartilhamento: CONTROLLED

## Contexto
Os produtos precisam ser vendidos separadamente ou como plataforma integrada sem criar acoplamento de banco ou exposição automática de dados.

## Decisão
1. Produtos são domínios independentes, com APIs e deploy próprios quando necessário.
2. Pulse Core centraliza identidade, organizações, memberships, autorização, grants e auditoria.
3. Pulse Connect intermedeia APIs, webhooks e eventos versionados.
4. Compartilhamento é negado por padrão e depende de sharing grant explícito com escopo, finalidade, validade e revogação.
5. REST versionado para operações síncronas; eventos assíncronos para fatos de domínio.
6. Persistência pertence ao domínio; não há SELECT direto em tabelas de outro produto.
7. PostgreSQL RLS, tenant context confiável no backend e testes negativos são obrigatórios.
8. Outbox/Inbox e consumidores idempotentes garantem confiabilidade.
9. Firebase Auth é provedor inicial de identidade; autorização organizacional fica no Pulse Core.
10. ADA permanece separada e integra apenas por contrato explícito.

## Consequências
Maior controle de privacidade e menor acoplamento, com custo adicional de catálogo de permissões, contratos, auditoria e gestão de grants. Revogação deve afetar leituras e entregas futuras e acionar política de retenção para projeções. Redis Streams é transporte inicial, não fonte de verdade.

## Alternativas rejeitadas
Compartilhamento automático entre produtos da organização; banco único com acesso cruzado irrestrito; comunicação exclusivamente síncrona; adoção prematura de microserviços distribuídos e Kafka sem necessidade medida.
