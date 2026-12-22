# Automação
Terraform para a OCI, Ansible para o on-premises. Pipeline com `fmt`, `validate`, `plan` revisado e `apply` aprovado; estado em backend remoto.

**Cobre:** VCN, gateways, sub-redes, OKE, PostgreSQL, OCI Cache, Queue, budget e a política IAM do `queue-metrics`.

Também há o código do `queue-metrics` (`apps/`) e os manifestos dele e do `ScaledObject` (`k8s/`). Instale antes o KEDA pelo chart Helm oficial.

**Falta:** Load Balancer, WAF, NSGs detalhadas, DRG/VPN, Functions, KEDA, Vault e secret, demais políticas IAM, bancos lógicos, monitoramento e DR.

A security list do exemplo libera todo o tráfego interno da VCN. É só para laboratório; em produção, use NSGs com o mínimo necessário.

```bash
cd infra/terraform
terraform init
terraform plan -var-file=lab.tfvars
```
Variáveis obrigatórias estão em `variables.tf`. Não versione o `.tfvars`.
