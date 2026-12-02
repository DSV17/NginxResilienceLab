# nginx-resilience-lab

Laboratório de resiliência e observabilidade na camada de borda com Nginx.

Este projeto é uma arquitetura de referência do tipo produção, construída para demonstrar na prática como projetar, observar e recuperar um sistema quando uma dependência falha. Não é apenas um Nginx com proxy reverso: é um ambiente controlado onde falhas são provocadas de propósito e a recuperação é validada automaticamente.

## O problema que este projeto resolve

Configurar um proxy reverso é trivial. O difícil é responder com confiança a perguntas como:

- O que acontece com a API quando o cache cai?
- O sistema degrada de forma controlada ou quebra por completo?
- Como saber, em produção, que a recuperação foi bem-sucedida?
- Como validar tudo isso antes do deploy, de forma automatizada?

Este laboratório responde a essas perguntas com código executável, não com teoria.

## Arquitetura

O Nginx é o único ponto de entrada público. Ele faz proxy reverso para duas réplicas da API, que por sua vez conversam com o Redis. O Nginx está apenas na rede frontend-net e não tem acesso ao Redis. A API é o único serviço presente nas duas redes. Isso aplica o princípio do menor privilégio: mesmo que o Nginx seja comprometido, ele não alcança o banco de dados. O Redis não expõe portas para o host, sendo acessível apenas pela rede interna backend-net.

Fluxo de tráfego:

- Cliente acessa o Nginx na porta 8080.
- Nginx encaminha para o upstream api, resolvido pelo DNS interno do Docker para as duas réplicas.
- A API incrementa um contador no Redis e responde.
- O nginx-exporter lê o stub_status do Nginx e expõe métricas para o Prometheus na porta 9113.

## O que este projeto demonstra

- Segmentação de rede com isolamento entre borda e dados (frontend-net e backend-net).
- Proxy reverso e balanceamento de carga com Nginx e múltiplas réplicas da API.
- Rate limiting na camada de borda com limit_req e resposta 429.
- Healthcheck com dependência real: a API só é saudável se o Redis estiver acessível.
- Simulação ativa de falhas e validação automatizada de degradação e recuperação.
- Observabilidade com logs incluindo upstream_response_time e métricas via stub_status e Prometheus.
- Pipeline de CI que valida a sintaxe do Nginx, sobe a stack e executa o smoke test.

## Como executar

Pré-requisitos: Docker e Docker Compose v2.

Comandos:

- docker compose up -d --build
- ./scripts/verify.sh

O script verify.sh executa o seguinte fluxo:

1. Verifica que os containers estão ativos.
2. Confirma que GET /api/health retorna 200.
3. Para o Redis com docker compose stop redis.
4. Confirma que a API degrada para 503, uma falha controlada e não uma queda total.
5. Restaura o Redis, aguarda o healthcheck e reinicia a API para restabelecer a conexão.
6. Confirma que GET /api/health volta a retornar 200.

## Estrutura do repositório

- docker-compose.yml: orquestração, redes e healthchecks.
- app/: API Node.js com Express e ioredis, incluindo Dockerfile, .dockerignore, package.json e server.js.
- nginx/: nginx.conf com configuração principal, log_format e limit_req_zone; conf.d/default.conf com upstream, proxy_pass, rate limiting e stub_status.
- scripts/verify.sh: smoke test e simulação de desastre.
- monitoring/prometheus.yml: scrape config do nginx-exporter.
- .github/workflows/ci.yml: validação de sintaxe e smoke test no CI.

## Decisões de design e trade-offs

Por que o Redis não expõe porta para o host? Porque nada fora da rede backend-net precisa falar com ele. Expor portas desnecessariamente aumenta a superfície de ataque.

Por que o healthcheck da API consulta o Redis? Porque um healthcheck que só verifica se o processo está de pé é inútil. A API pode estar rodando e ainda assim incapaz de servir requisições. O endpoint /health reflete a capacidade real de atender, não apenas a existência do processo.

Por que o verify.sh reinicia a API após restaurar o Redis? Em cenários de falha de dependência, um restart controlado é uma estratégia válida de recuperação, o mesmo princípio do livenessProbe no Kubernetes. O laboratório demonstra que detectar, diagnosticar e restaurar faz parte do ciclo de vida, e o restart faz parte da restauração. A alternativa de reconexão automática do cliente foi testada, mas mostrou-se menos confiável quando o IP do container muda entre stop e start.

Por que sleep 15 no CI? É simples e didático. Uma evolução natural seria substituir por um loop que consulta docker compose ps até todos os serviços estarem healthy. Fica registrado como melhoria futura.

Por que o .env não é necessário? O projeto funciona com os defaults definidos no docker-compose.yml e no server.js. Um .env.example está disponível para quem quiser customizar portas ou habilitar autenticação no Redis.

## Melhorias futuras

- Substituir o sleep do CI por espera ativa baseada em healthchecks.
- Publicar os logs do Nginx como artefato do GitHub Actions quando o pipeline falhar.
- Adicionar HTTPS com certificados gerenciados e renovação automática.
- Migrar o stub_status para uma rede de monitoring dedicada, restringindo ainda mais o acesso.
- Comparar este arranjo com um ALB gerenciado em nuvem e documentar quando cada um é mais adequado.

## Referências

- Documentação oficial do Nginx: https://nginx.org/en/docs/
- nginx-prometheus-exporter: https://github.com/nginx/nginx-prometheus-exporter
- Docker Compose, depends_on e healthchecks: https://docs.docker.com/compose/compose-file/
- ioredis, retryStrategy: https://github.com/redis/ioredis
