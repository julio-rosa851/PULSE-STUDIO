# ADR-0001 — Monorepo e backend híbrido

- Status: Aceita como direção arquitetural
- Data: 2026-12-23
- Escopo: Pulse Studio

## Contexto
Os produtos Pulse precisam compartilhar padrões, componentes e infraestrutura sem perder isolamento de domínio, cliente e propriedade intelectual.

## Decisão
Adotar monorepo como organização do código Pulse Studio e backend híbrido. Pulse Studio é prioridade. Produtos podem ter serviços e ciclos próprios dentro do monorepo, respeitando limites de domínio.

## Consequências
- Padronização de lint, testes, segurança e CI.
- Reuso por packages.
- Deploy independente por aplicação/serviço quando necessário.
- Isolamento de dados e configurações por produto/tenant.
- Migração gradual, com inventário, testes e histórico preservado.

## Limites
ADA não faz parte deste monorepo. Integrações serão explícitas e desacopladas.
