# Pulse Core

Primeiro domínio compartilhado da plataforma Pulse. Esta etapa implementa a API HTTP inicial de identidade e organizações.

## Endpoints implementados
- `GET /health/live`: processo ativo.
- `GET /health/ready`: conectividade básica com PostgreSQL.
- `GET /api/v1/me`: perfil da identidade autenticada.
- `GET /api/v1/organizations`: organizações com membership ativo.
- `POST /api/v1/organizations`: cria organização, papéis padrão, membership owner e auditoria pela função transacional do banco.

Todas as rotas `/v1` exigem Firebase ID token no header `Authorization: Bearer <token>`.

## Configuração local
1. Python 3.11+ e PostgreSQL 15+.
2. Instale as dependências: `pip install -e ".[dev]"`.
3. Copie `.env.example` para `.env` e ajuste `DATABASE_URL` e `FIREBASE_PROJECT_ID`.
4. Configure Application Default Credentials do Google ou informe `FIREBASE_CREDENTIALS_PATH` apontando para arquivo local fora do repositório.
5. Execute a migração SQL com uma role de migração controlada.
6. Inicie: `uvicorn pulse_core.main:app --app-dir src --reload`.
7. A documentação OpenAPI ficará em `/docs` no ambiente local.

Não versione `.env`, JSON de service account, tokens, chaves ou URLs com credenciais.

## Segurança e tenancy
- Firebase Admin valida assinatura, issuer/audience, expiração e revogação do token.
- O UID/subject vem exclusivamente do token validado; nunca de body, query ou header customizado.
- `core.resolve_external_user` só é chamada depois da validação Firebase.
- O contexto `app.user_id` / `app.tenant_id` usa `set_config(..., true)`, dentro da transação.
- O cliente não escolhe tenant nesta primeira API. A listagem deriva organizações do membership autenticado; criação deriva o owner do usuário autenticado.
- A role de runtime deve ser diferente da role proprietária, sem SUPERUSER, BYPASSRLS ou ownership de tabelas.
- Use HTTPS fora do ambiente local e restrinja CORS aos domínios reais.

## Limitações e validação pendente
Esta entrega não implementa convites, troca/seleção explícita de organização, gestão de papéis, grants de compartilhamento ou endpoints administrativos. O readiness verifica apenas conectividade SQL, não a presença/versão das migrações nem a saúde do Firebase.

Os arquivos e testes unitários iniciais foram adicionados ao repositório, mas ainda precisam ser executados em ambiente Python. A API não foi validada contra PostgreSQL/Supabase ou projeto Firebase reais. Antes de produção, aplicar a migração corrigida, configurar grants mínimos para a role de runtime e executar os testes negativos de isolamento multi-tenant.
