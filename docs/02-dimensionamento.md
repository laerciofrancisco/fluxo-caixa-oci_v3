# Dimensionamento

Simultaneidade = 50 req/s x 0,2 s = **10 requisições**. O requisito exige ao menos 47,5 req/s bem-sucedidas.

| Recurso | Inicial | Máximo |
|---|---|---|
| Nós OKE (E5.Flex, 1 OCPU = 2 vCPU, 8 GB) | 3 | 6 |
| Pods de cada API (250m a 500m CPU, 256 a 512 MiB) | 2 | 6 |
| Consolidador (KEDA) | 1 | 6 |
| Functions (256 MB) | sob demanda | |
| PostgreSQL (2 OCPU, 32 GB por nó) | primário + réplica | vertical e réplicas de leitura |
| OCI Cache (2 GB por nó) | 2 nós | vertical |
| Load Balancer flexível | 10 Mbps | 100 Mbps |

Valores de partida, não medidos. Confirme shapes e mínimos disponíveis na região.

## Variação de demanda
Réplicas = teto(pico previsto / (vazão por pod x 0,7)), mínimo 2. Em promoções, elevar o mínimo antes do pico.

## Validação
`k6 run -e BASE_URL=https://seu-ambiente tests/carga-consolidado.js`
