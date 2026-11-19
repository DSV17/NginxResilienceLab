# nginx-resilience-lab

> Laboratório de resiliência e observabilidade na camada de borda com Nginx.

## O que este projeto demonstra
- [ ] Arquitetura com segmentação de rede (frontend-net / backend-net)
- [ ] Proxy reverso e balanceamento de carga com Nginx
- [ ] Simulação ativa de falhas e recuperação automática
- [ ] Métricas expostas via nginx-prometheus-exporter
- [ ] Pipeline de CI que valida sintaxe e faz smoke test

## Como executar

    docker compose up -d
    ./scripts/verify.sh

## Diagrama de arquitetura
<!-- Substitua por um diagrama Mermaid ou imagem -->

## Evidências (screenshots)
<!-- Cole aqui o output do verify.sh e o erro 504 capturado durante a simulação -->
