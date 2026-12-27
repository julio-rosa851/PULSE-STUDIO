# Inventário GitHub — Pulse Studio e projetos relacionados

- Data da auditoria: 2026-12-23
- Conta auditada: julio-rosa851
- Escopo: repositórios retornados pela listagem da conta conectada.
- Método: metadados do repositório, branch padrão, árvore Git recursiva, README e package.json quando existentes.
- Limitação: este inventário é estrutural. Não executa o código, não inspeciona todo o conteúdo de cada arquivo, não valida deploys/ambientes e não prova estado funcional. Projetos privados inacessíveis ao conector podem não aparecer.

## Resumo

Foram encontrados 17 repositórios. 16 possuem árvore Git consultável; `jhlanchessistema` está vazio. O inventário não encontrou um repositório explicitamente chamado ADA. Portanto, ADA não deve ser presumida como nenhum dos projetos JARVIS nem incorporada ao monorepo até seu repositório correto ser identificado.

## Inventário

| Repositório | Visibilidade | Branch | Arquivos na árvore | Classificação preliminar | Destino recomendado |
|---|---:|---|---:|---|---|
| PULSE-STUDIO | Público | main | 16 | Núcleo Pulse Studio atual; Next.js 14/React 18/TypeScript, inclui ZIP de starter e arquivo .env.local versionado | Manter como monorepo principal; auditar e proteger segredos |
| pulse-food-jh-lanches | Privado | main | 185 | Pulse Food/JH Lanches; Vite + React 19 + Express/tRPC + Drizzle/MySQL/TiDB; testes e build documentados | Produto Pulse Food; manter implantação/cliente JH isolados |
| agenda-pulse-multisegmento | Privado | main | 201 | Sistema de agendamento multissegmento; Vite + React 19 + Express/tRPC + Drizzle/MySQL, Stripe, S3 | Candidato a produto Pulse; validar escopo e nome comercial antes de mover |
| A-AIATARIA- | Público | main | 46 | Sistema de gestão/cardápio para açaí; Node/Express + Supabase | Solução vertical/cliente; avaliar como configuração/vertical do Pulse Food, sem fundir antes da comparação |
| SISTEMA-IA-JH-LANCHES | Público | main | 45 | Sistema de gestão de lanchonete com IA; Node/Express, Firebase, arquivos HTML/CSS/JS, Firestore rules e Docker | Legado/variante JH Lanches; comparar com Pulse Food antes de migrar |
| JH-LANCHESTS1 | Público | main | 8 | Painel de pedidos e atendimento com Express, Socket.IO e whatsapp-web.js | Legado/experimento de WhatsApp; não usar automação não oficial como padrão comercial |
| JH-LANCHE-PREVIEW | Público | main | 3 | Preview do sistema de lanchonete; HTML/Node | Arquivar como referência após confirmar dependências |
| JHLANCHES | Público | main | 3 | Repositório com README mínimo, sem implementação detectada na árvore | Referência/placeholder; não migrar sem conteúdo adicional |
| jhlanchessistema | Público | main | 0 | Repositório vazio | Sem migração; confirmar se pode ser arquivado/excluído depois |
| JARVIS-2.10 | Privado | master | 69 | Automação de vendas/atendimento com IA; Next.js 14, FastAPI, SQLite/PostgreSQL configurável e Docker | Projeto independente em avaliação; não assumir que seja ADA |
| JARVISV2 | Público | main | 19 | Assistente empresarial multiagente; FastAPI + React/Vite, JWT e integrações IA descritas | Projeto experimental de IA; avaliar componentes reutilizáveis, não importar inteiro |
| JARVIS-CORE | Público | main | 4 | README descreve monitoramento inteligente/IA adaptativa; workflow Azure | Projeto experimental/infra; auditar arquivos e histórico antes de decidir |
| auto-atend | Privado | main | 2 | README descreve triagem de atendimento por intenção e handoff humano; somente README e LICENSE detectados | Candidato conceitual a Pulse Connect; confirmar código-fonte fora do GitHub |
| COZINHA-INTELIGENTE-IA | Público | main | 2 | README descreve receitas assistidas por IA; sem implementação detectada na árvore | Projeto pessoal/experimento; manter fora do núcleo até decisão |
| ROYALE-BARBEARIA- | Privado | main | 13 | Sistema de gerenciamento de barbearia; HTML/CSS/JS e Node | Projeto de cliente; destino clients/royale-barbearia |
| Binho-tattoo- | Privado | main | 2 | README descreve app de agendamento; sem implementação detectada na árvore | Projeto de cliente/rascunho; validar conteúdo antes de migrar |
| VENDAFLUX | Público | main | 1 | README descreve sistema de operações para afiliados; sem código detectado na árvore | Ideia/protótipo; avaliar relação com Pulse Seller AI/Commerce |

## Regras de classificação

1. **Núcleo empresarial:** somente PULSE-STUDIO.
2. **Produtos Pulse:** Pulse Food e agenda multissegmento são candidatos a módulos próprios, sujeitos à validação funcional e de domínio.
3. **Projetos de clientes:** Royale Barbearia, Binho Tattoo e instâncias específicas JH devem permanecer isolados em `clients/` ou em repositórios separados quando houver necessidade de deploy/segurança independente.
4. **Legados e protótipos:** versões JH antigas, JARVIS, COZINHA IA, auto-atend e VENDAFLUX não devem ser mesclados automaticamente.
5. **ADA:** nenhum repositório identificado explicitamente como ADA nesta listagem. Manter ADA fora deste monorepo. Identificar o repositório correto antes de qualquer integração.
6. **Repositórios vazios ou só com README:** não inventar código nem tratá-los como aplicações funcionais.

## Ordem recomendada de migração

### Fase 0 — Segurança e preservação
- Tornar o repositório principal privado durante auditoria, se possível.
- Rotacionar credenciais potencialmente expostas no histórico de PULSE-STUDIO.
- Fazer clones/espelhos completos de cada repositório, preservando branches, tags e histórico.
- Registrar proprietário, finalidade, deploy, domínio, banco, integrações e segredos fora do Git.

### Fase 1 — Produto Pulse Food
- Comparar pulse-food-jh-lanches com SISTEMA-IA-JH-LANCHES, JH-LANCHESTS1, JH-LANCHE-PREVIEW, JHLANCHES, A-AIATARIA- e JHLANCHESSISTEMA.
- Definir pulse-food-jh-lanches como candidato de base pela documentação e estrutura mais completa, sem apagar os demais.
- Separar configurações de cliente/tenant, remover dados reais e validar regras de acesso.
- Manter vertical Açaí como configuração/projeto separado até testes de equivalência.

### Fase 2 — Agenda
- Auditar agenda-pulse-multisegmento, modelo de dados, autenticação, billing, integrações e multi-tenancy.
- Decidir se vira produto oficial Pulse ou solução vertical reutilizável.

### Fase 3 — IA e automações
- Comparar JARVISV2, JARVIS-2.10, JARVIS-CORE e auto-atend por funcionalidade, código e licença.
- Extrair somente bibliotecas genéricas aprovadas para packages; manter produtos independentes até decisão.
- Não classificar qualquer JARVIS como ADA sem confirmação explícita.

### Fase 4 — Clientes e protótipos
- Migrar Royale Barbearia e Binho Tattoo como projetos isolados ou manter repositórios separados.
- Resolver protótipos sem código e repositórios vazios por decisão explícita.

## Próximos passos técnicos obrigatórios

- Executar clone completo e análise local de cada repo.
- Verificar package managers, lockfiles, versões de runtime, scripts, testes, builds e licenças.
- Detectar segredos com ferramenta dedicada e rotacionar credenciais; não publicar resultados sensíveis.
- Mapear bancos, migrations, storage, webhooks, OAuth e URLs de callback.
- Gerar matriz de dependências e diagrama de domínios.
- Criar plano de migração com origem/destino por caminho, testes de regressão e rollback.
- Não apagar, arquivar, tornar privado ou fundir repositórios sem decisão explícita.

## Snapshot de contagem

As contagens de arquivos acima representam a árvore Git na branch padrão consultada no momento da auditoria, não o número total de linhas ou arquivos locais ignorados.
