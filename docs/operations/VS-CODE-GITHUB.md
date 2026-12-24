# Operação — VS Code + GitHub

## Clonar
```bash
git clone https://github.com/julio-rosa851/PULSE-STUDIO.git
cd PULSE-STUDIO
code .
```

Para trabalhar na branch de organização:
```bash
git checkout chore/centralize-pulse-studio
```

## Rotina
1. Atualize a branch antes de começar.
2. Crie branch por tarefa: feat/, fix/, docs/ ou chore/.
3. Faça alterações pequenas e verificáveis.
4. Execute lint, testes e build aplicáveis.
5. Abra Pull Request para main.
6. Aguarde revisão humana antes de merge e deploy.

## Ambiente
- Nunca compartilhe .env.local, tokens, chaves privadas ou credenciais.
- Use .env.example apenas com nomes de variáveis e valores vazios/fictícios.
- Configure segredos no ambiente de deploy/secret manager.
- Se um segredo foi publicado, revogue/rotacione; apagar o arquivo em um commit não remove o valor do histórico Git.

## Importante
O repositório atual contém Next.js na raiz. Não converter para workspace pnpm/Turborepo até inventariar o código e validar os scripts.
