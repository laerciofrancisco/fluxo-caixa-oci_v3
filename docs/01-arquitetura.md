# Arquitetura e decisões

## Topologia
```mermaid
flowchart TB
  U[Usuários]
  subgraph ONP[On-premises]
    VM[VMs atuais<br/>origem e rollback]
    CORP[Sistemas corporativos]
    FW[Firewall / VPN]
  end
  subgraph SP[OCI São Paulo - VCN 10.30.0.0/16]
    DRG[DRG]
    LB[Load Balancer + WAF<br/>sub-rede pública 10.30.0.0/24]
    subgraph OKE[OKE - 10.30.4.0/22 - 3 fault domains]
      L[Lançamentos]
      C[Consolidado]
      W[Consolidador]
      K[KEDA]
      M[queue-metrics]
    end
    FN[Functions]
    subgraph DATA[Sub-rede de dados 10.30.8.0/24]
      DB[(PostgreSQL<br/>primário + réplica)]
      R[(OCI Cache)]
    end
    Q[[OCI Queue]]
    V[Vault]
    MON[Monitoring e Logging]
  end
  subgraph VIN[OCI Vinhedo - DR]
    DBR[(PostgreSQL warm standby)]
  end
  U -->|443| LB
  LB --> L
  LB --> C
  L --> DB
  L -.-> Q
  Q -.-> W
  M -->|GetStats| Q
  K -->|consulta HTTP| M
  K -->|ajusta 1 a 6 pods| W
  W --> DB
  C --> R
  C --> DB
  FN --> DB
  L --> V
  VM <--> FW
  CORP <--> FW
  FW <-->|IPsec| DRG
  DRG <--> OKE
  DB -.->|replicação| DBR
  OKE --> MON
```

## Fluxo de um lançamento
1. O usuário envia o lançamento por HTTPS; o WAF inspeciona.
2. A API grava o lançamento e o evento (*outbox*) na mesma transação.
3. Um publicador envia os eventos pendentes para a OCI Queue.
4. O consolidador atualiza o saldo e só apaga a mensagem **depois do commit**.
5. Eventos repetidos são ignorados pelo ID único, e o cache é invalidado.

## Kubernetes e serverless
- **OKE:** APIs e consolidador. O KEDA escala o consolidador pelo tamanho da fila.

## Escala pela fila
O KEDA consulta o serviço `queue-metrics`, que lê as mensagens visíveis pela operação `GetStats`, usando Workload Identity com permissão somente de leitura. Ele fica em `apps/queue-metrics`, e os manifestos em `k8s/`. Se a consulta falhar três vezes, o KEDA mantém 2 réplicas.
- **OCI Functions:** fechamento diário e conciliação entre lançamentos e saldo, chamados por agendamento.

## Decisões
| Decisão | Motivo |
|---|---|
| Consolidador no OKE, e não Connector Hub + Functions | O conector apaga a mensagem ao transferi-la; a documentação consultada não descreve o que ocorre se a função falhar. No OKE, a aplicação controla a confirmação e a DLQ |
| OCI Queue | Fila gerenciada, com DLQ e autorização por IAM |
| Idempotência na aplicação | A entrega pode se repetir |
| OCI Database with PostgreSQL | Transações e serviço gerenciado |
| Um sistema de banco, dois bancos | Menor custo; limitar conexões por usuário |
| OKE Enhanced | Workload Identity para acesso aos serviços sem chave fixa |

## Híbrido e migração
VPN e IaC primeiro; depois réplica dos dados, consolidado, lançamentos e, por fim, estabilização com as VMs antigas como retorno por 30 a 60 dias. O retorno precisa sincronizar o que foi gravado na OCI.

| Modelo | Vantagens | Desafios |
|---|---|---|
| On-premises | Investimento feito, controle | Capacidade fixa, DR caro |
| Nuvem | Elasticidade, serviços gerenciados | Custo variável, novas competências |
| Híbrido | Migração gradual | Dependência do link, dois ambientes para operar |

## Resiliência
Retry com backoff e jitter, circuit breaker no consolidado, timeouts curtos, DLQ com alerta, rate limiting no WAF, probes e PodDisruptionBudget.

## Evoluções futuras
Bancos separados por serviço, aplicação ativa em duas regiões e GitOps.
