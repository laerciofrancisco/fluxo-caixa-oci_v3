# Fluxo de Caixa: arquitetura híbrida (Oracle Cloud + on-premises)

Proposta para o desafio de Arquiteto de Soluções em Infraestrutura da empresa fictícia XPTO, versão OCI.

| Requisito | Resposta da arquitetura |
|---|---|
| Lançamentos não pode parar se o consolidado cair | Transactional outbox + OCI Queue |
| Consolidado: 50 req/s, perda máxima de 5% | Saldo pré-calculado, OCI Cache, 2 a 6 réplicas, teste k6 |
| Alta disponibilidade | Fault domains na região São Paulo (há um só availability domain) |
| Recuperação de desastre | Warm standby em Vinhedo + Full Stack DR |
| Custos | Autoscaling, tags, budgets e revisão mensal |
| Automação | Terraform (OCI) e Ansible (on-premises) |

```mermaid
flowchart LR
  U[Usuários] -->|HTTPS| LB[Load Balancer + WAF]
  LB --> L[API Lançamentos<br/>OKE]
  LB --> C[API Consolidado<br/>OKE]
  L -->|transação + outbox| DBL[(PostgreSQL<br/>lancamentos)]
  L -.->|publica eventos| Q[[OCI Queue<br/>+ DLQ]]
  Q -.-> W[Consolidador<br/>OKE + KEDA]
  W --> DBC[(PostgreSQL<br/>consolidado)]
  C --> R[(OCI Cache)]
  C --> DBC
  FN[OCI Functions<br/>fechamento e conciliação] --> DBC
  FN --> DBL
  ON[On-premises] <-->|Site-to-Site VPN| L
```

## Documentação
1. [Arquitetura e decisões](docs/01-arquitetura.md)
2. [Dimensionamento](docs/02-dimensionamento.md)
3. [Rede, segurança e modelo OSI](docs/03-rede-seguranca.md)
4. [FinOps](docs/04-finops.md)
5. [Recuperação de desastre](docs/05-dr.md)
6. [Monitoramento e observabilidade](docs/06-observabilidade.md)
7. [Automação](docs/07-automacao.md)

## Premissas
- Região primária `sa-saopaulo-1`, DR em `sa-vinhedo-1`.
- Latência alvo do consolidado: p95 de até 200 ms.
- Pico de lançamentos: até 20 req/s.
- Menos de 100 GB no primeiro ano.
- Atraso aceito no consolidado: até 1 minuto.

## Escopo
Proposta de arquitetura, sem código das aplicações (há apenas o serviço auxiliar `queue-metrics`). O Terraform é parcial e as metas ainda precisam ser comprovadas em teste.
