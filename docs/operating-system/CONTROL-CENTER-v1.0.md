# Pulse Control Center v1.0

Status: especificação funcional e técnica; implementação pendente de auditoria e execução.

## 1. Objetivo

O Control Center é a primeira interface operacional do Pulse Studio Operating System. Deve oferecer visão unificada da operação interna sem substituir o Pulse Core nem expor diretamente dados ou ferramentas privilegiadas.

## 2. Perfis iniciais

- Owner: visão global e aprovações críticas.
- Operations Manager: projetos, tarefas, filas e qualidade.
- Commercial: leads, clientes, propostas e acompanhamento.
- Creative: briefs, ativos e entregáveis criativos.
- Engineering: tarefas técnicas, testes, releases e incidentes.
- Finance/Analytics: indicadores financeiros e relatórios autorizados.
- Auditor/Read-only: consulta de registros permitidos.

A matriz final de permissões deve ser validada antes de produção. Princípio de menor privilégio.

## 3. Navegação inicial

1. Overview: saúde operacional, tarefas, alertas e indicadores.
2. Work Queue: tarefas atribuídas, aguardando execução, bloqueadas e concluídas.
3. Agents: catálogo, versões, estado, permissões e consumo.
4. Approvals: ações pendentes, contexto, risco, payload e decisão.
5. Workflows: execuções, etapas, falhas e reprocessamento.
6. Projects: projetos internos e de clientes, com isolamento.
7. Activity/Audit: trilha de eventos e ações.
8. Integrations: conexões, status, escopos e falhas sem revelar segredos.
9. Settings: membros, papéis, políticas, limites e preferências.

## 4. Indicadores

Exibir somente dados calculados a partir de fontes reais:
- tarefas abertas, em execução, bloqueadas e concluídas;
- aprovações pendentes e tempo de espera;
- taxa de sucesso e falha por workflow/agente;
- projetos por estado e prazo;
- leads e propostas, quando CRM estiver integrado;
- consumo e custo estimado de IA;
- disponibilidade de integrações;
- incidentes e alertas de segurança.

Todo indicador deve informar período, fonte, horário de atualização e definição da métrica. Não mostrar números fictícios como se fossem produção.

## 5. Estados

AgentTask:
- queued
- awaiting_approval
- running
- succeeded
- failed
- cancelled
- expired

Workflow:
- draft
- active
- paused
- succeeded
- failed
- cancelled

Approval:
- pending
- approved
- rejected
- expired
- revoked

Transições devem ser validadas no backend. Não permitir transições arbitrárias no frontend.

## 6. Fluxo de aprovação

1. Agente solicita ação e apresenta justificativa.
2. Backend calcula risco e aplica política.
3. Se aprovação for necessária, cria ApprovalRequest imutável associada ao digest do payload.
4. Control Center apresenta solicitante, agente, tenant, ação, destino, impacto, dados envolvidos e evidências.
5. A pessoa autorizada aprova ou rejeita.
6. Backend revalida autorização, validade, payload e política.
7. A ação é executada uma única vez, com idempotência.
8. Resultado e decisão são registrados em auditoria.

## 7. API inicial proposta

Rotas conceituais; confirmar convenções existentes antes de implementar:
- GET /api/control-center/overview
- GET /api/tasks
- GET /api/tasks/{task_id}
- POST /api/tasks
- GET /api/agents
- GET /api/agents/{agent_id}
- GET /api/approvals
- POST /api/approvals/{approval_id}/decision
- GET /api/workflows
- GET /api/workflows/{workflow_id}/runs
- GET /api/audit/events
- GET /api/integrations/status

Todas as rotas privadas exigem autenticação, autorização server-side, escopo tenant e validação de entrada. Paginação, filtros, limites e versionamento são obrigatórios.

## 8. Requisitos de interface

- Layout responsivo desktop/mobile.
- Estados vazios, carregamento, erro e acesso negado.
- Navegação acessível por teclado.
- Datas e horários em timezone do usuário, mantendo UTC no backend.
- Filtros persistidos apenas conforme política de privacidade.
- Ações críticas com confirmação contextual.
- Sem botões decorativos ou ações sem implementação.
- Não exibir segredos, tokens ou payloads sensíveis sem autorização.

## 9. Critérios de aceite

- Usuário sem sessão não acessa páginas nem APIs privadas.
- Usuário de tenant A não visualiza registros de tenant B.
- Métricas exibidas correspondem a consultas reais e possuem definição.
- A fila atualiza estados a partir do backend.
- Aprovação rejeitada ou expirada não executa a ação.
- Alteração de payload invalida aprovação.
- Todas as decisões e mudanças relevantes aparecem na trilha de auditoria.
- Interface funciona em telas móveis e desktop.