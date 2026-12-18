#!/usr/bin/env bash
# ==============================================================================
# 🧪 [TESTE] Deploy do Worker pela CI da Banca (banca#93)
# ==============================================================================
# Contrato permanente: docs/dev/deploy-worker-ci.md
# - O .forgejo/workflows/ci.yml tem um job `deploy-worker` que publica o
#   Worker (src/worker.js) via `wrangler deploy`, para os headers de
#   segurança chegarem à resposta viva — o bundle do Kombinat
#   (deploy-site) nunca redeploya o Worker.
# - O job corre na imagem hermética ghcr.io/lumenpink/gost-ci-deploy
#   (wrangler pré-instalado): nada de instalar ferramentas no workflow.
# - A credencial é o segredo do repo CLOUDFLARE_API_TOKEN, referenciado
#   via ${{ secrets.CLOUDFLARE_API_TOKEN }} — nunca um valor literal.
# - O job só corre na main (needs: [test] + guarda de ref) e regenera os
#   assets (./build.sh + gerar-pratilera) antes do deploy.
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

FJ_CI=".forgejo/workflows/ci.yml"
DEPLOY_IMAGE="ghcr.io/lumenpink/gost-ci-deploy:latest"

echo "================================================================="
echo "🧪 [TESTE] Deploy do Worker pela CI (banca#93)"
echo "================================================================="

check "workflow da forja existe ($FJ_CI)" test -f "$FJ_CI"

if [ -f "$FJ_CI" ]; then
    # Bloco do job deploy-worker (da linha do job até ao próximo job ou EOF)
    JOB_BLOCK="$(awk '/^  deploy-worker:/{flag=1} flag' "$FJ_CI")"
    export JOB_BLOCK

    in_job() { bash -c 'grep -q "$1" <<< "$JOB_BLOCK"' _ "$1"; }

    check "job deploy-worker existe" \
        bash -c "grep -qE '^  deploy-worker:' '$FJ_CI'"
    check "job usa a imagem gost-ci-deploy (wrangler pré-instalado)" \
        in_job "image: $DEPLOY_IMAGE"
    check "job depende do test (needs)" \
        in_job "needs: \[test\]"
    check "job só corre na main (guarda de ref)" \
        in_job "if: github.ref == 'refs/heads/main'"
    check "job referencia o segredo CLOUDFLARE_API_TOKEN" \
        in_job 'secrets\.CLOUDFLARE_API_TOKEN'
    check "job regenera os assets (./build.sh)" \
        in_job '\./build\.sh'
    check "job regenera a Pratilera (gerar-pratilera)" \
        in_job 'gerar-pratilera\.py'
    check "job publica o Worker (wrangler deploy)" \
        in_job 'wrangler deploy'
    check "job não instala ferramentas em runtime (sem npm install/-g, npx, pip install, apt)" \
        bash -c "! grep -qE 'npm (install|i) |npx |pip install|apt-get|apk add' <<< \"\$JOB_BLOCK\""
    check "nenhum token Cloudflare literal no workflow (sem valor de segredo)" \
        bash -c "! grep -qE 'CLOUDFLARE_API_TOKEN:[[:space:]]*[\"'\"'\"']?[A-Za-z0-9_-]{20,}' '$FJ_CI'"
fi

echo "================================================================="
echo "📊 Resultado: $PASS passaram, $FAIL falharam"
echo "================================================================="

if [ "$FAIL" -gt 0 ]; then
    exit 1
fi
echo "✅ Contrato do deploy do Worker íntegro."
