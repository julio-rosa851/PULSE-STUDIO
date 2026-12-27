# Recuperação do núcleo — Fase 0

## Objetivo

Restaurar a aplicação Next.js existente sem sobrescrever o repositório, antes de iniciar a migração para o monorepo.

## Estado confirmado

- O repositório principal contém Next.js 14.2.15, React 18.3.1 e TypeScript 5.5.4.
- A raiz atual não contém uma entrada de aplicação `app/` ou `pages/`.
- O starter está armazenado em `pulse-studio-nextjs.zip` (237.870 bytes na branch principal consultada).
- Existem duas configurações concorrentes: `next.config.mjs` e `next.config.ts`.
- A branch de centralização adiciona regras para ignorar arquivos de ambiente, mantendo `.env.example`.
- A existência de `.env.local` no histórico exige auditoria. A presença do arquivo, isoladamente, não prova que havia credenciais válidas; qualquer segredo real encontrado deve ser revogado.

## Regra de segurança

Não extraia o ZIP diretamente sobre a raiz do repositório. Não substitua arquivos existentes. Primeiro faça a inspeção em uma pasta temporária, compare a estrutura e valide as dependências.

## Inspeção no Windows / PowerShell

Na raiz do repositório, com a branch `chore/centralize-pulse-studio` atualizada:

```powershell
git status --short
git pull origin chore/centralize-pulse-studio
powershell -ExecutionPolicy Bypass -File .\scripts\inspect-starter-archive.ps1
```

O script:
1. Calcula o SHA-256 do ZIP.
2. Lista as entradas do arquivo.
3. Bloqueia caminhos absolutos e tentativas de path traversal.
4. Extrai apenas para uma pasta temporária em `$env:TEMP`.
5. Lista os arquivos que podem representar a entrada Next.js.
6. Não altera nem sobrescreve arquivos do repositório.

Se a pasta temporária já existir, informe outro destino:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\inspect-starter-archive.ps1 -OutputPath "$env:TEMP\pulse-studio-starter-inspection-02"
```

## Próxima revisão técnica

Após a inspeção, comparar:
- `package.json` e lockfiles;
- diretórios `app/`, `pages/`, `src/`, `public/`;
- configurações Next, TypeScript, ESLint e PostCSS;
- dependências e versões;
- variáveis de ambiente exigidas (sem compartilhar valores);
- scripts, testes e integrações.

Só então será criado um plano de restauração para `apps/web` ou para a estrutura escolhida. A migração será feita em branch separada e com rollback documentado.

## Critérios para encerrar a Fase 0

- Aplicação restaurada sem perda do starter original.
- Uma única configuração Next.js.
- Variáveis locais fora do Git e segredos históricos auditados.
- Dependências atualizadas com compatibilidade verificada.
- Build, lint, typecheck e testes automatizados executáveis.
- CI validando pull requests.
