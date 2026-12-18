#!/usr/bin/env bash
# ==============================================================================
# 🧪 [TESTE] Deploy do Worker pela CI da Banca (banca#93)
# ==============================================================================
# Contrato permanente: docs/dev/deploy-worker-ci.md
# - O .forgejo/workflows/ci.yml publica o Worker (src/worker.js) via
#   `wrangler deploy`, para os headers de segurança chegarem à resposta
#   viva — o bundle do Kombinat (deploy-site) nunca redeploya o Worker.
# - Os assets são construídos na imagem gost-ci-banca (a única com
#   jq/python3 para build.sh + gerar-pratilera) e entregues por
#   artifact ao job deploy-worker, que corre na imagem hermética
#   ghcr.io/lumenpink/gost-ci-deploy (wrangler pré-instalado): nada de
#   instalar ferramentas em nenhum workflow.
# - A credencial é o segredo do repo CLOUDFLARE_API_TOKEN, referenciado
#   via ${{ secrets.CLOUDFLARE_API_TOKEN }} — nunca um valor literal.
# - Ambos os jobs só correm na main, a jusante do job test.
# Mutação (ph7, manual): detetadas as 3 mutações sobre o ci.yml —
# wrangler deploy→whoami, imagem do worker trocada, segredo trocado;
# ficheiro restaurado e suite verde depois de cada uma.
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
BANCA_IMAGE="ghcr.io/lumenpink/gost-ci-banca:latest"

echo "================================================================="
echo "🧪 [TESTE] Deploy do Worker pela CI (banca#93)"
echo "================================================================="

check "workflow da forja existe ($FJ_CI)" test -f "$FJ_CI"

if [ -f "$FJ_CI" ]; then
    # Bloco de um job: da linha "  <job>:" até ao próximo job ou EOF.
    job_block() {
        awk -v job="  $1:" '
            $0 == job {flag=1; next}
            flag && /^  [a-zA-Z0-9_-]+:/ {flag=0}
            flag' "$FJ_CI"
    }
    ASSETS_BLOCK="$(job_block deploy-worker-assets)"
    WORKER_BLOCK="$(job_block deploy-worker)"
    export ASSETS_BLOCK WORKER_BLOCK

    in_assets() { bash -c 'grep -q "$1" <<< "$ASSETS_BLOCK"' _ "$1"; }
    in_worker() { bash -c 'grep -q "$1" <<< "$WORKER_BLOCK"' _ "$1"; }

    check "job deploy-worker-assets existe" \
        bash -c "grep -qE '^  deploy-worker-assets:' '$FJ_CI'"
    check "assets constroem na imagem gost-ci-banca (jq/python3)" \
        in_assets "image: $BANCA_IMAGE"
    check "assets dependem do test (needs)" \
        in_assets "needs: \[test\]"
    check "assets só correm na main (guarda de ref)" \
        in_assets "if: github.ref == 'refs/heads/main'"
    check "assets executam ./build.sh" \
        in_assets '\./build\.sh'
    check "assets executam gerar-pratilera.py" \
        in_assets 'gerar-pratilera\.py'
    check "assets sobem o site como artifact" \
        in_assets 'upload-artifact'

    check "job deploy-worker existe" \
        bash -c "grep -qE '^  deploy-worker:' '$FJ_CI'"
    check "worker usa a imagem gost-ci-deploy (wrangler pré-instalado)" \
        in_worker "image: $DEPLOY_IMAGE"
    check "worker depende dos assets (needs)" \
        in_worker "needs: \[deploy-worker-assets\]"
    check "worker só corre na main (guarda de ref)" \
        in_worker "if: github.ref == 'refs/heads/main'"
    check "worker referencia o segredo CLOUDFLARE_API_TOKEN" \
        in_worker 'secrets\.CLOUDFLARE_API_TOKEN'
    check "worker recebe os assets por artifact" \
        in_worker 'download-artifact'
    check "worker publica o Worker (wrangler deploy)" \
        in_worker 'wrangler deploy'
    check "nenhum dos jobs instala ferramentas em runtime" \
        bash -c "! grep -qE 'npm (install|i) |npx |pip install|apt-get|apk add' <<< \"\$ASSETS_BLOCK\$WORKER_BLOCK\""
    check "nenhum token Cloudflare literal no workflow" \
        bash -c "! grep -qE 'CLOUDFLARE_API_TOKEN:[[:space:]][A-Za-z0-9_-]{20,}' '$FJ_CI'"
fi

echo "================================================================="
echo "📊 Resultado: $PASS passaram, $FAIL falharam"
echo "================================================================="

if [ "$FAIL" -gt 0 ]; then
    exit 1
fi
echo "✅ Contrato do deploy do Worker íntegro."
