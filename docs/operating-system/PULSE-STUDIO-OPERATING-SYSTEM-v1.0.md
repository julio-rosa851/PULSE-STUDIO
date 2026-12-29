# Pulse Studio Operating System v1.0

Status: especificação arquitetural aprovada para implementação; não representa funcionalidades já entregues.
Branch de documentação: docs/pulse-operating-system-v1

## 1. Objetivo e limites

O Pulse Studio Operating System (PSOS) é o modelo operacional interno da Pulse Studio. Ele coordena pessoas, agentes, processos, projetos e indicadores usando os componentes da arquitetura oficial Pulse. Não é um novo produto comercial, não substitui o Pulse Core e não funde serviços, demonstrações e produtos.

Separação obrigatória:
- Pulse Studio: empresa principal de tecnologia e desenvolvimento.
- Demo Center: ambiente comercial/demonstrativo.
- Produtos Pulse: produtos proprietários independentes.
- Projetos personalizados: serviços, receita e aquisição de clientes.
- PSOS: operação interna que utiliza a plataforma e os componentes Pulse.

## 2. Decisões de governança

- Autonomia dos agentes: supervisionada.
- Primeira prioridade: Pulse Control Center.
- Autoridade central: Pulse Core.
- Orquestração: Agent Manager.
- Memória: Memory Engine.
- Processos: Workflow Engine.
- Segurança: Security Engine.
- Compartilhamento de dados: controlado.
- Arquitetura comercial: produtos e serviços independentes, com integrações autorizadas.
- Desenvolvimento e versionamento: VS Code + GitHub.
- Backend: abordagem híbrida, preservando a arquitetura oficial.

## 3. Princípios não negociáveis

1. Nenhum agente concede permissões a si mesmo, altera políticas ou amplia seu próprio escopo.
2. Agentes só acessam ferramentas e dados concedidos por política explícita.
3. Ações externas sensíveis exigem aprovação humana.
4. Toda execução deve ser rastreável por tenant, usuário solicitante, agente, tarefa, workflow e correlação.
5. Dados de organizações diferentes permanecem isolados.
6. Compartilhamento entre produtos ocorre por contratos e permissões, nunca por acesso irrestrito ao banco.
7. Falhas, recusas, aprovações, reexecuções e efeitos externos devem ser auditáveis.
8. A saída de um agente é uma proposta até passar pelas validações e aprovações exigidas.
9. O PSOS não cria um segundo núcleo, memória, motor de workflow ou sistema de identidade.
10. Funcionalidades descritas neste documento são requisitos propostos até serem implementadas e testadas.

## 4. Arquitetura lógica

Fluxo de autoridade:

Usuário/Operador -> Pulse Control Center -> autenticação e autorização do Pulse Core -> Agent Manager / Workflow Engine -> serviços e agentes especializados -> validação -> aprovação humana quando necessária -> adaptador de integração ou serviço de produto -> auditoria e métricas.

Responsabilidades:
- Pulse Core / Kernel: identidade, organizações, políticas, configuração, auditoria e contexto autorizado.
- ADA Core: capacidades de assistência e inteligência, sob políticas do Core.
- Agent Manager: catálogo, ciclo de vida, despacho, coordenação, limites, timeout, retry e estado das tarefas.
- Memory Engine: memória com escopo, proveniência, retenção e regras de acesso.
- Knowledge Graph: relações entre entidades e conhecimento autorizado.
- Workflow Engine: processos determinísticos, estados, transições, compensações e aprovações.
- Component Engine: componentes reutilizáveis e versionados.
- Template Engine: modelos de projetos, processos e entregáveis.
- Builder Engine: construção de aplicações e artefatos.
- Deploy Engine: publicação controlada e rastreável.
- Security Engine: políticas, autorização, segredos, proteção e avaliação de risco.
- Infraestrutura: PostgreSQL, Redis, armazenamento de objetos, filas, backup, gateway, proxy, CDN, monitoramento e logs.

## 5. Departamentos operacionais internos

Os departamentos são agrupamentos funcionais da operação, não novos produtos nem novos núcleos:

### Comercial
Prospecção, pesquisa de empresas, qualificação, CRM, propostas, negociação, acompanhamento e pós-venda.

### Criativo e Marketing
Briefing, planejamento, copywriting, design, imagens, vídeo, campanhas, revisão e métricas. Publicações externas exigem aprovação humana e credenciais autorizadas.

### Engenharia
Arquitetura, desenvolvimento, revisão de código, testes, segurança, documentação, release e manutenção. Agentes podem propor alterações; merge e deploy seguem controles humanos e CI.

### Operações
Onboarding, gestão de projetos, tarefas, prazos, capacidade, qualidade, aprovações e entrega.

### Inteligência e Financeiro
Indicadores, custos, receitas, conciliação, análise de desempenho e retrospectiva. Agentes não executam pagamentos, movimentações ou compromissos financeiros sem autorização humana específica.

## 6. Níveis de risco e aprovação

- R0 — leitura e análise de dados autorizados: execução automática dentro do escopo.
- R1 — criação de rascunhos, planos, relatórios e artefatos internos: execução automática; revisão conforme política.
- R2 — alteração de dados operacionais, envio de mensagens individuais, mudanças em CRM ou criação de compromissos: aprovação humana ou política explícita com limites, conforme configuração do tenant.
- R3 — publicação pública, campanhas pagas, contratos, pagamentos, exclusão em massa, alteração de permissões, deploy de produção e ações legais/financeiras: aprovação humana explícita obrigatória.

A aprovação deve ser vinculada a uma ação concreta, payload, destinatário/ambiente, escopo, validade e identidade do aprovador. Qualquer alteração material do payload invalida a aprovação anterior.

## 7. Contratos de execução

Entidades mínimas:
- AgentDefinition: identidade, versão, finalidade, instruções, ferramentas permitidas e política.
- AgentTask: tenant_id, requester_id, agent_id, workflow_id, objective, input_ref, risk_level, approval_policy, idempotency_key, correlation_id, status e timestamps.
- AgentResult: task_id, status, output_ref, evidence_refs, validation_results, usage e errors.
- ApprovalRequest: action_digest, requested_by, approver, scope, expires_at, decision, reason e audit_ref.
- WorkflowEvent: event_id, event_type, schema_version, tenant_id, aggregate_id, correlation_id, causation_id, occurred_at e payload_ref.
- AuditRecord: actor_type, actor_id, tenant_id, action, resource, outcome, policy_decision, correlation_id e timestamp.

Não armazenar segredos, tokens ou dados pessoais desnecessários em payloads de eventos ou logs.

## 8. Comunicação e persistência

- REST/API para operações síncronas e consultas.
- Eventos versionados para comunicação assíncrona.
- Webhooks para integrações externas, com assinatura, validação, idempotência e proteção contra replay.
- PostgreSQL como persistência transacional.
- Redis/filas para despacho, cache e coordenação temporária, sem tratá-lo como fonte de verdade.
- Object Storage para arquivos e artefatos, com metadados e políticas de acesso.
- Outbox transacional para publicação confiável de eventos.
- Retry com backoff, dead-letter queue, timeout e operações idempotentes.

## 9. Multi-tenancy e memória

Toda consulta e mutação deve ser escopada pelo tenant validado no servidor. Não confiar em tenant_id fornecido apenas pelo cliente. Aplicar autorização por organização, usuário, papel, recurso e ação; considerar RLS no PostgreSQL como defesa adicional.

Escopos de memória:
- pessoal do usuário;
- operacional da organização;
- conhecimento compartilhado explicitamente autorizado;
- memória técnica interna da Pulse.

Memória deve registrar origem, data, finalidade, versão, política de retenção e permissões. A recuperação deve filtrar autorização antes de compor o contexto do agente.

## 10. Observabilidade e controle de custos

Registrar métricas de tarefas por agente, latência, taxa de sucesso, falhas, retries, aprovações, recusas, consumo de tokens, custo estimado, chamadas de ferramentas e resultados de workflows. Definir limites por tenant, agente e workflow. Não registrar conteúdo sensível integral em logs por padrão.

## 11. Critérios de aceite do PSOS v1.0

- Um operador autenticado acessa o Control Center com permissões verificadas.
- O Control Center mostra tarefas, estados, aprovações e eventos reais.
- Um operador consegue iniciar uma tarefa autorizada e acompanhar seu ciclo.
- O Agent Manager despacha tarefas com limites e correlação.
- Uma tarefa de risco R3 não executa sem aprovação humana explícita.
- A aprovação é invalidada quando o payload aprovado muda.
- Dois tenants não conseguem acessar dados um do outro, inclusive por APIs e recuperação de memória.
- Eventos são versionados, idempotentes e auditáveis.
- Falhas podem ser inspecionadas e reprocessadas com segurança.
- Testes automatizados cobrem autorização, isolamento, estados e fluxos de aprovação.

## 12. Fora do escopo desta versão

- Autonomia irrestrita de agentes.
- Publicação ou envio externo sem controle.
- Pagamentos automáticos.
- Autoalteração de políticas ou permissões.
- Novo produto comercial chamado Operating System.
- Substituição das definições oficiais do Pulse Core.
- Migração tecnológica ampla antes de auditoria do repositório.

## 13. Estado de implementação

Este documento formaliza decisões e requisitos. A implementação só deve ser considerada concluída quando houver código no repositório, testes executados, revisão de segurança e evidência de funcionamento.