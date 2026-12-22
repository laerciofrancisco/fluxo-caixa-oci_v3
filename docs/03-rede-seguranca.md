# Rede, segurança e modelo OSI

| Uso | Protocolo | Justificativa |
|---|---|---|
| Usuários | HTTPS (TLS 1.2+) | Cifra e inspeção pelo WAF |
| Administração | SSH por chave via OCI Bastion | Sem porta 22 pública |
| Kubernetes | API privada e IAM | Identidade individual e auditoria |
| Fila, banco e cache | HTTPS, PostgreSQL e Redis com TLS | Tráfego cifrado |
| Híbrido | IPsec com dois túneis; FastConnect se necessário | Redundância |
| Monitoramento | OTLP/HTTPS; SNMPv3 on-premises | Cifra e autenticação |

## Controles
Compartimentos por ambiente, políticas IAM de menor privilégio, NSGs, Service Gateway para os serviços Oracle, segredos no Vault, Cloud Guard e logs de auditoria.

## Modelo OSI
| Camada | O que verificar |
|---|---|
| 1 e 2 | Links, VLANs, erros de interface e MTU on-premises |
| 3 | Route tables, DRG, faixas sobrepostas, Network Path Analyzer |
| 4 | NSGs e security lists; `nc -zv` nas portas 443, 5432 e 6379 |
| 5 | Estado dos túneis IPsec e pool de conexões |
| 6 | `openssl s_client` e validade de certificados |
| 7 | `curl -v`, `dig`, logs do Load Balancer e do WAF |
