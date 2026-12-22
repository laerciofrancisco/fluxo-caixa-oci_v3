# FinOps
- **Informar:** defined tags de projeto, ambiente, dono e centro de custo; Cost Analysis; estimativa no OCI Cost Estimator antes de provisionar.
- **Controlar:** budget por compartimento com alertas em 50%, 80% e 100%; quotas em não produção.
- **Otimizar:** shapes flexíveis ajustados por métrica; autoscaling; desligar não produção fora do horário; instâncias preemptivas só para cargas tolerantes; retenção de logs definida.
- **Licenças e contrato:** verificar se o contrato Oracle da empresa traz créditos ou benefícios aplicáveis.
- **Operar:** revisão mensal e indicador de custo por mil lançamentos.

| Item | Produção | Não produção |
|---|---|---|
| Réplica do PostgreSQL | Sim | Não |
| Warm standby em Vinhedo | Sim | Não |
| Cache com 2 nós | Sim | 1 nó |
