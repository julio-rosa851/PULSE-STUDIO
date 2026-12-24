# Pulse Studio

Plataforma central da empresa Pulse Studio. Este repositório é o ponto de entrada do monorepo, da documentação técnica, dos produtos próprios e dos projetos de clientes.

## Princípios
- Pulse Studio é a organização e plataforma principal.
- Arquitetura monorepo; backend híbrido, definido por domínio e necessidade.
- Isolamento multi-tenant obrigatório nos produtos SaaS.
- Componentes reutilizáveis ficam em `packages/`; dados e código de clientes permanecem isolados.
- Publicação, deploy e integração de código gerado por IA exigem revisão e aprovação humana.
- Segredos nunca são versionados.

## Começar
1. Leia [a visão de arquitetura](docs/architecture/OVERVIEW.md).
2. Consulte [as decisões arquiteturais](docs/decisions/).
3. Siga [o guia VS Code + GitHub](docs/operations/VS-CODE-GITHUB.md).
4. Copie `.env.example` para o arquivo local apropriado e preencha os valores fora do Git.

## Estrutura
- `apps/`: aplicações da plataforma.
- `services/`: serviços de backend.
- `packages/`: bibliotecas e componentes compartilhados.
- `products/`: produtos oficiais Pulse.
- `infra/`: infraestrutura e deploy.
- `clients/`: projetos de clientes, isolados.
- `docs/`: documentação, histórico e roadmap.
- `governance/`: segurança, qualidade e processos.

## Produtos e limites
A ADA é um produto/projeto independente. Não é incorporada ao núcleo Pulse Studio. Compartilhamento de infraestrutura ou integração só ocorre por contratos explícitos, APIs autenticadas e autorização.

## Estado atual
Esta branch adiciona a estrutura e a documentação-base. O código preexistente permanece preservado; a migração dos arquivos atuais para a estrutura final depende de auditoria e testes.
