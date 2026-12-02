#!/usr/bin/env bash
# verify.sh - Smoke test + simulação de desastre
# Fluxo esperado:
#   1. Verificar que todos os containers estão healthy
#   2. curl /health -> esperar 200
#   3. docker stop redis
#   4. curl /health -> esperar 504 ou status degradado
#   5. docker start redis
#   6. curl /health -> esperar 200 novamente


#!/usr/bin/env bash
set -euo pipefail

BASE_URL="http://localhost:8080/api"
HEALTH_URL="http://localhost:8080/api/health"

echo ">>> [1/5] Verificando containers..."
docker compose ps

echo ">>> [2/5] Testando saúde da API via Nginx..."
STATUS=$(curl -s -o /dev/null -w "%{http_code}" "$HEALTH_URL" || true)
if [[ "$STATUS" != "200" ]]; then
  echo "FALHA: esperado 200, obtido $STATUS"
  exit 1
fi
echo "OK: API saudável (200)"

echo ">>> [3/5] Parando o Redis para simular falha..."
docker compose stop redis

# Aguarda um instante para a API detectar a queda
sleep 3

echo ">>> [4/5] Verificando degradação (esperado 503)..."
STATUS_DEGRADED=$(curl -s -o /dev/null -w "%{http_code}" "$HEALTH_URL" || true)
if [[ "$STATUS_DEGRADED" != "503" ]]; then
  echo "FALHA: esperado 503, obtido $STATUS_DEGRADED"
  docker compose start redis  # restaura antes de sair
  exit 1
fi
echo "OK: API degradada conforme esperado (503)"

echo ">>> [5/5] Restaurando o Redis e validando recuperação..."
docker compose start redis

# Aguarda o Redis ficar healthy (não apenas "started")
for i in {1..15}; do
  if docker compose ps redis | grep -q "healthy"; then
    echo "Redis está healthy."
    break
  fi
  sleep 1
done

# Reinicia a API para forçar uma nova conexão limpa
echo "Reiniciando a API para restabelecer conexão..."
docker compose restart api

# Aguarda a API ficar healthy novamente
for i in {1..15}; do
  STATUS_RECOVERED=$(curl -s -o /dev/null -w "%{http_code}" "$HEALTH_URL" || true)
  if [[ "$STATUS_RECOVERED" == "200" ]]; then
    echo "OK: recuperação bem-sucedida (200)"
    echo ">>> Laboratório validado com sucesso."
    exit 0
  fi
  sleep 1
done

echo "FALHA: API não recuperou após restaurar o Redis (último status: $STATUS_RECOVERED)"
exit 1
