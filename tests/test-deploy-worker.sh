#!/usr/bin/env bash
# ==============================================================================
# 🧪 [TESTE] Deploy do Worker pela CI da Banca (banca#93)
# ==============================================================================
# Contrato permanente: docs/dev/deploy-worker-ci.md
# - O .forgejo/workflows/ci.yml publica o Worker (src/worker.js) via
#   `wrangler deploy`, para os headers de segurança chegarem à resposta
#   viva — o bundle do Kombinat (deploy-site) nunca redeploya o Worker.
# - O job deploy-worker corre na imagem hermética
#   ghcr.io/lumenpink/gost-ci-deploy (wrangler pré-instalado): nada de
#   instalar ferramentas no workflow.
# - Os assets são o bundle que o deploy-site publica no registo
#   genérico da Gambi (site.tar.gz, leitura pública): o job depende do
#   deploy-site (needs), baixa o tarball da versão do VERSION e
#   descompacta para site/ antes do wrangler deploy. Sem artifacts
#   (upload/download-artifact v4 não é suportado por esta forja).
# - A credencial é o segredo do repo CLOUDFLARE_API_TOKEN, referenciado
#   via ${{ secrets.CLOUDFLARE_API_TOKEN }} — nunca um valor literal.
# - O job só corre na main.
# Mutação (ph7, ciclo v1): detetadas 3 mutações sobre o ci.yml —
# wrangler deploy→whoami, imagem trocada, segredo trocado.
# Mutação (ph7, ciclo v2): detetadas 3/3 — needs trocado para [test],
# bundle site.tar.gz→site.zip (apanhada após reforço da verificação
# do URL completo), artifact reintroduzido.
# Mutação (ph7, ciclo _headers): SAMEORIGIN reintroduzido no
# site/_headers — detetada pelas verificações de coerência.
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
    JOB_BLOCK="$(awk '/^  deploy-worker:/{flag=1; next} flag && /^  [a-zA-Z0-9_-]+:/{flag=0} flag' "$FJ_CI")"
    export JOB_BLOCK
    in_job() { bash -c 'grep -q "$1" <<< "$JOB_BLOCK"' _ "$1"; }

    check "job deploy-worker existe" \
        bash -c "grep -qE '^  deploy-worker:' '$FJ_CI'"
    check "job usa a imagem gost-ci-deploy (wrangler pré-instalado)" \
        in_job "image: $DEPLOY_IMAGE"
    check "job depende do deploy-site (needs — consome o bundle dele)" \
        in_job "needs: \[deploy-site\]"
    check "job só corre na main (guarda de ref)" \
        in_job "if: github.ref == 'refs/heads/main'"
    check "job referencia o segredo CLOUDFLARE_API_TOKEN" \
        in_job 'secrets\.CLOUDFLARE_API_TOKEN'
    check "job baixa o bundle site.tar.gz do registo genérico" \
        in_job 'api/packages/lumen/generic/banca/[^"]*/site\.tar\.gz'
    check "job deriva a versão do ficheiro VERSION" \
        in_job 'cat VERSION'
    check "job descompacta o bundle (tar -xzf)" \
        in_job 'tar -xzf'
    check "job publica o Worker (wrangler deploy)" \
        in_job 'wrangler deploy'
    check "job não usa artifacts (upload/download-artifact fora)" \
        bash -c "! grep -qE 'upload-artifact|download-artifact' '$FJ_CI'"
    check "job não instala ferramentas em runtime" \
        bash -c "! grep -qE 'npm (install|i) |npx |pip install|apt-get|apk add' <<< \"\$JOB_BLOCK\""
    check "nenhum token Cloudflare literal no workflow" \
        bash -c "! grep -qE 'CLOUDFLARE_API_TOKEN:[[:space:]][A-Za-z0-9_-]{20,}' '$FJ_CI'"
    # Coerência das duas camadas de headers (Worker × site/_headers):
    # o _headers prevalece nos assets — valores divergentes vencem o Worker.
    check "_headers declara X-Frame-Options: DENY (como o Worker)" \
        grep -q "X-Frame-Options: DENY" site/_headers
    check "_headers sem X-Frame-Options divergente (SAMEORIGIN fora)" \
        bash -c "! grep -q 'X-Frame-Options: SAMEORIGIN' site/_headers"
    check "Worker declara X-Frame-Options DENY" \
        grep -q '"X-Frame-Options": "DENY"' src/worker.js
fi

echo "================================================================="
echo "📊 Resultado: $PASS passaram, $FAIL falharam"
echo "================================================================="

if [ "$FAIL" -gt 0 ]; then
    exit 1
fi
echo "✅ Contrato do deploy do Worker íntegro."
