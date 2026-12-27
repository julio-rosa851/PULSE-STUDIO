# Visão de arquitetura — Pulse Studio

## Direção aprovada
- Repositório monorepo.
- Pulse Studio como prioridade de execução.
- Backend híbrido, selecionado por domínio e necessidade.
- Firebase usado apenas nos serviços adequados; não substitui automaticamente PostgreSQL.
- PostgreSQL como persistência principal prevista; Redis para cache/filas quando necessário.
- Next.js/React no projeto web atual; padronização final depende de inventário.
- Docker, CI/CD, testes, observabilidade, backups e documentação.

## Camadas
1. Experiência: aplicações web e painéis.
2. API/gateway: autenticação, validação, rate limit e roteamento.
3. Domínios: Core, CRM, Food, ERP, Commerce, RH e Seller AI.
4. Dados: PostgreSQL, Redis, armazenamento de objetos e backups.
5. Integrações: conectores e APIs com escopos mínimos.
6. Operação: logs, métricas, tracing, alertas e auditoria.

## Multi-tenancy
- Toda consulta e mutação deve ser escopada por organização no servidor.
- RBAC por organização, equipe e recurso.
- Testes negativos contra acesso cruzado entre tenants.
- Segredos separados por ambiente.
- Auditoria de ações administrativas e acesso a dados sensíveis.

## Limite ADA
ADA permanece independente. Não compartilhar banco, autenticação, segredos ou deploy por padrão. Integração futura somente por API versionada, autenticação própria e contrato explícito.

Este documento registra direção arquitetural, não comprova implementação. Decisões específicas devem ser registradas em ADRs.
