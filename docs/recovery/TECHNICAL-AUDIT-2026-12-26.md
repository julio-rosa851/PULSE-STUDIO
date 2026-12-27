# Auditoria técnica do núcleo — 26/12/2026

## Escopo e limite

Auditoria documental e estática dos arquivos acessíveis na branch `chore/centralize-pulse-studio`. Não foi possível executar o ZIP, instalar dependências, iniciar serviços ou validar Firebase/PostgreSQL reais neste ambiente. Não declarar o produto pronto para produção com base nesta auditoria.

## Estado confirmado

### Aplicação web

- Raiz declara Next.js 14.2.15, React 18.3.1 e TypeScript 5.5.4.
- A árvore da raiz não contém uma aplicação Next em `app/`, `pages/` ou `src/app/`.
- O starter está guardado em `pulse-studio-nextjs.zip`; o arquivo é binário e não pôde ser inspecionado pelo conector GitHub nesta sessão.
- Existem `next.config.mjs` e `next.config.ts` com configuração equivalente. Não remover nenhum até comparar com o starter e validar a compatibilidade da versão Next.js.
- `eslint.config.mjs` está praticamente vazio; a regra `lint` usa `next lint`. A configuração ESLint e o comando devem ser revistos após restaurar a aplicação.
- Não há evidência de testes web executáveis na raiz.
- A auditoria anterior reportou quatro vulnerabilidades de dependências de produção. A contagem precisa ser repetida localmente com `npm audit --omit=dev` e `npm audit` após instalar o lockfile; não atualizar versões às cegas.

### Pulse Core

- Serviço FastAPI com validação de Firebase ID token via Firebase Admin, PostgreSQL/SQLAlchemy async e endpoints iniciais de identidade/organizações.
- Migração SQL cria identidade, organizações, memberships, papéis, permissões, instalações, grants e auditoria, com RLS.
- O CI `Pulse Core CI` executou com conclusão `success` em execuções recentes da branch, incluindo a execução vinculada à PR #2. Isso valida somente o job configurado: instalação do pacote, aplicação da migração, smoke test PostgreSQL e testes unitários. Não valida a aplicação Next.js nem um projeto Firebase real.
- Testes atuais cobrem validação Pydantic e um smoke test PostgreSQL de isolamento; faltam testes HTTP/auth, casos negativos abrangentes de RLS, readiness e concorrência de criação de organização.
- A documentação do serviço já reconhece que grants mínimos, Firebase real e testes negativos adicionais são pré-requisitos antes de produção.

## Riscos e ações

| Prioridade | Achado | Ação necessária |
|---|---|---|
| Crítica | Histórico contém referência a `.env.local` versionado | Inspecionar localmente sem publicar valores; revogar qualquer credencial real; decidir limpeza do histórico com backup e coordenação dos clones |
| Alta | Aplicação Next não está extraída | Inspecionar o ZIP em pasta temporária; comparar dependências e arquivos antes de migrar |
| Alta | Quatro vulnerabilidades reportadas anteriormente | Reexecutar npm audit; identificar pacote direto/transitivo e corrigir com lockfile atualizado e build |
| Alta | Duas configurações Next concorrentes | Escolher uma após confirmar compatibilidade com Next 14 e conteúdo do starter |
| Alta | Sem CI para a aplicação web | Criar pipeline web depois de recuperar uma entrada válida e scripts confiáveis |
| Média | Lint e testes web não estabelecidos | Padronizar ESLint, TypeScript, testes unitários e smoke/build |
| Média | Pulse Core ainda sem validação Firebase real | Testar credenciais de ambiente de desenvolvimento, revogação, audience/project e falhas de rede |
| Média | Cobertura de autorização/RLS ainda pequena | Ampliar testes negativos para leitura e escrita cruzada, papéis e grants |

## Controles adicionados nesta etapa

- Dependabot semanal para npm na raiz e pip em `services/pulse-core`.
- Workflow Gitleaks em pull requests e pushes relevantes, com histórico completo.
- O scan automatizado não substitui a rotação de credenciais nem garante remoção de segredos antigos. Se encontrar segredo real, revogar primeiro.

## Próxima sequência executável

1. Executar `scripts/inspect-starter-archive.ps1` em clone local.
2. Compartilhar somente a listagem de arquivos e metadados; nunca compartilhar conteúdo de `.env.local`.
3. Comparar o starter com a raiz e elaborar patch de restauração em branch própria.
4. Restaurar a aplicação sem apagar o ZIP original.
5. Consolidar configuração, scripts e dependências; executar build, lint, typecheck, testes e auditoria npm.
6. Adicionar CI web e proteção de PR.
7. Só depois planejar migração de diretórios para o monorepo.

## Critério de aceite

A Fase 0 só será considerada concluída quando o web build for reproduzível, os testes passarem, o scan de segredos estiver analisado, dependências estiverem corrigidas e houver rollback documentado.
