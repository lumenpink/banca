#!/usr/bin/env bash
# ==============================================================================
# 🧪 [TESTE] Deploy do Worker — contrato pós-banca#131
# ==============================================================================
# Contrato permanente: docs/dev/ci-e-espelho-github.md
# (o contrato anterior, docs/dev/deploy-worker-ci.md do banca#93,
# foi aposentado em 2026-12-20.)
#
# - O job deploy-worker do .forgejo/workflows/ci.yml (wrangler
#   deploy na CI da forja) NÃO existe mais: .forgejo/workflows/
#   foi removido no banca#131 e o Actions da Gambi está desligado.
# - Quem publica o Worker (src/worker.js + assets) é o Kombinat,
#   a partir do manifesto ci_ready pós-verde no GitHub
#   (kombinat#77). Nenhum workflow deste repo corre wrangler nem
#   referencia segredo da Cloudflare.
# - A coerência de headers entre o Worker e o site/_headers
#   (lição do #93/#126) continua a guardar-se aqui: o código do
#   Worker não mudou, só o veículo de publicação.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

PASS=0
FAIL=0

check() {
    local desc="$1"
    shift
    echo -n "-> $desc... "
    if "$@" >/dev/null 2>&1; then
        echo "✅ OK"
        PASS=$((PASS + 1))
    else
        echo "❌ FALHOU"
        FAIL=$((FAIL + 1))
    fi
}

echo "================================================================="
echo "🧪 [TESTE] Deploy do Worker via Kombinat (banca#131)"
echo "================================================================="

check ".forgejo/workflows/ removido" \
    bash -c "test ! -d .forgejo/workflows"
check "nenhum workflow corre wrangler deploy" \
    bash -c "! grep -rq 'wrangler deploy' .github/workflows/"
check "nenhum workflow referencia segredo da Cloudflare" \
    bash -c "! grep -rq 'CLOUDFLARE_API_TOKEN' .github/workflows/"
check "contrato vigente aponta o deploy do Worker pro Kombinat" \
    grep -q "kombinat#77" docs/dev/ci-e-espelho-github.md
check "contrato antigo marcado aposentado" \
    grep -q "APOSENTADO em 2026-12-20" docs/dev/deploy-worker-ci.md
check "delivery.toml declara a frente de site da Banca" \
    grep -q 'name = "banca"' .gost/delivery.toml

# Coerência das duas camadas de headers (Worker × site/_headers):
# o _headers prevalece nos assets — valores divergentes vencem o Worker.
check "_headers declara X-Frame-Options: DENY (como o Worker)" \
    grep -q "X-Frame-Options: DENY" site/_headers
check "_headers sem X-Frame-Options divergente (SAMEORIGIN fora)" \
    bash -c "! grep -q 'X-Frame-Options: SAMEORIGIN' site/_headers"
check "Worker declara X-Frame-Options DENY" \
    grep -q '"X-Frame-Options": "DENY"' src/worker.js

echo "================================================================="
echo "📊 Resultado: $PASS passaram, $FAIL falharam"
echo "================================================================="

if [ "$FAIL" -gt 0 ]; then
    exit 1
fi
echo "✅ Contrato do deploy do Worker íntegro."
