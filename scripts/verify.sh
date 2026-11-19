#!/usr/bin/env bash
# verify.sh - Smoke test + simulação de desastre
# Fluxo esperado:
#   1. Verificar que todos os containers estão healthy
#   2. curl /health -> esperar 200
#   3. docker stop redis
#   4. curl /health -> esperar 504 ou status degradado
#   5. docker start redis
#   6. curl /health -> esperar 200 novamente
set -euo pipefail

echo "TODO: implementar verificações"
