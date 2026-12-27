# Contratos de integração Pulse

Fonte da verdade:
- APIs HTTP: OpenAPI em packages/contracts/openapi.
- Eventos: JSON Schema em packages/contracts/events.
- Envelope: CloudEvents 1.0 com extensões Pulse.
- Versões publicadas são imutáveis.

Regras:
1. Nome: com.pulse.<produto>.<recurso>.<ação>.v<major>.
2. Mudança compatível pode adicionar campos opcionais; mudança incompatível exige nova versão major.
3. Nunca reutilizar versão publicada com semântica diferente.
4. Payload contém somente dados mínimos; nunca tokens ou segredos.
5. Evento organizacional inclui tenantid derivado do contexto validado do produtor.
6. Entrega at-least-once; consumidores deduplicam por id.
7. Consumidor valida dataschema e type antes de processar.
8. CI valida exemplos e detecta breaking changes.

Evento inicial: com.pulse.food.product.cost_changed.v1.
Todo contrato exige revisão do domínio proprietário, teste de compatibilidade e changelog.
