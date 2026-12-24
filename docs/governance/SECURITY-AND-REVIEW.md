# Segurança e aprovação humana

- Não versionar segredos, tokens, chaves, certificados ou arquivos de ambiente reais.
- Autorização sempre validada no backend.
- Privilégio mínimo para usuários, serviços e integrações.
- Separação entre desenvolvimento, homologação e produção.
- Dados de clientes isolados por tenant e ambiente.
- Logs não devem armazenar senhas, tokens ou dados sensíveis desnecessários.
- Dependências e imagens de container devem ser verificadas.

## Aprovação humana
Código produzido por IA ou automações deve passar por revisão humana, testes e validação de segurança antes de merge, publicação ou deploy.

## Incidente de credenciais
1. Revogar/rotacionar imediatamente.
2. Identificar serviços e ambientes afetados.
3. Remover arquivo do estado atual.
4. Avaliar limpeza do histórico Git; forks e caches podem manter cópias.
5. Registrar incidente sem incluir o segredo.
