# Configuração Firebase Authentication + Supabase PostgreSQL

Esta é a configuração oficial de desenvolvimento do Pulse Studio. Firebase Authentication fornece identidade; Supabase hospeda o PostgreSQL; FastAPI valida Firebase ID tokens e aplica autorização/RLS. O frontend Next.js nunca recebe credenciais administrativas nem a senha do banco.

## 1. Criar os projetos

### Firebase
1. Acesse https://console.firebase.google.com/ e crie um projeto dedicado ao Pulse Studio.
2. Em Authentication → Sign-in method, habilite os provedores necessários ao MVP (recomendação inicial: e-mail/senha).
3. Em Project settings → General, registre um app Web e copie apiKey, authDomain, projectId e appId para as variáveis NEXT_PUBLIC_FIREBASE_*.
4. Em Authentication → Settings → Authorized domains, mantenha apenas os domínios de desenvolvimento e produção utilizados.
5. Para o backend local, crie uma service account em Project settings → Service accounts e armazene o JSON fora do repositório. Defina FIREBASE_CREDENTIALS_PATH com o caminho local. Não envie o JSON por chat, e-mail ou commit.
6. Em produção, prefira Application Default Credentials/identidade de workload do provedor de hospedagem em vez de arquivo JSON persistente.

### Supabase
1. Acesse https://supabase.com/dashboard e crie um projeto dedicado ao Pulse Studio, escolhendo região adequada e guardando a senha do banco em gerenciador de senhas.
2. Em Project Settings → Database, copie a connection string PostgreSQL. Ajuste o driver para postgresql+asyncpg e preencha DATABASE_URL no ambiente privado do FastAPI. Use conexão direta quando suportada; caso contrário, use o pooler indicado pelo painel e respeite modo e porta.
3. O backend deve usar usuário de runtime dedicado, sem SUPERUSER, sem BYPASSRLS e sem ownership das tabelas. Não use a credencial postgres/admin na aplicação.
4. Aplique a migração services/pulse-core/database/migrations/0001_core_identity_and_access.sql usando conexão administrativa temporária e controlada. Depois configure grants da role de runtime conforme o README do Pulse Core.
5. Não habilite acesso direto do navegador às tabelas core. O acesso passa pelo FastAPI; RLS é defesa adicional, não substitui autorização.

## 2. Variáveis

- Frontend local: copie .env.example para .env.local na raiz e preencha apenas as quatro variáveis públicas NEXT_PUBLIC_FIREBASE_* e NEXT_PUBLIC_APP_URL.
- Backend local: configure DATABASE_URL, FIREBASE_PROJECT_ID, FIREBASE_CREDENTIALS_PATH e CORS_ORIGINS no ambiente de services/pulse-core. O serviço lê .env no diretório de execução.
- NEXT_PUBLIC_* não pode conter senhas, service account, JWT secret ou chaves administrativas.
- DATABASE_URL, JSON da service account e demais segredos não podem ser enviados ao GitHub, incluídos em imagens Docker ou compartilhados no chat.
- Em deploy, cadastrar segredos no gerenciador de variáveis do backend; cadastrar somente variáveis públicas do Firebase no ambiente de build do frontend.

## 3. Fluxo de autenticação

1. O usuário autentica no Firebase no frontend.
2. O frontend obtém o Firebase ID token e o envia como Authorization: Bearer <token> ao FastAPI.
3. O FastAPI valida assinatura, emissor, projeto e revogação usando Firebase Admin.
4. Somente após validação, o backend resolve o usuário local e aplica contexto transacional de tenant.
5. O banco aplica RLS com role de runtime não privilegiada.

Nunca aceite user_id ou tenant_id enviados livremente pelo cliente como prova de identidade.

## 4. Teste de conexão

- Firebase: validar login no frontend e chamar endpoint protegido com ID token real.
- Supabase: executar /health/ready e confirmar status ready após aplicar migrações e grants.
- Fluxo completo: criar organização com usuário autenticado, listar organizações do próprio usuário e confirmar que outro usuário não consegue ler dados de outro tenant.
- Não considerar integração concluída apenas porque variáveis estão preenchidas.

## 5. Incidentes e rotação

Se uma chave administrativa ou senha tiver sido commitada, revogue/rotacione primeiro no provedor, depois remova o segredo do histórico Git conforme procedimento de resposta a incidente. Adicionar .env.local ao .gitignore não apaga versões já commitadas.
