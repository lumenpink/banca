#!/usr/bin/env bash
# ==============================================================================
# 🧪 [TESTE] Contrato do espelho de checks no GitHub Actions (#80)
# ==============================================================================
# Contrato permanente: docs/dev/ci-e-espelho-github.md
# - O espelho (.github/workflows/ci.yml) contém SOMENTE os checks do job
#   `test` canônico, com guarda de servidor, imagem do GHCR e nenhum segredo.
# - Publish (deploy-site), dispatch e qualquer credencial ficam fora dele.
# - Os workflows canônicos (.forgejo/workflows/) leem a imagem gost-ci-banca
#   do GHCR, mesma tag.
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

GH_WORKFLOW=".github/workflows/ci.yml"
FJ_CI=".forgejo/workflows/ci.yml"
FJ_DISPATCH=".forgejo/workflows/dispatch.yml"
GHCR_IMAGE="ghcr.io/lumenpink/gost-ci-banca:latest"
OLD_IMAGE="gambi.2lp.in/lumen/gost-ci-banca"

echo "================================================================="
echo "🧪 [TESTE] Espelho de checks no GitHub Actions (#80)"
echo "================================================================="

check "espelho existe ($GH_WORKFLOW)" test -f "$GH_WORKFLOW"

if [ -f "$GH_WORKFLOW" ]; then
    check "guarda de servidor github.com presente" \
        grep -q "if: github.server_url == 'https://github.com'" "$GH_WORKFLOW"
    check "imagem do espelho é a do GHCR" \
        grep -q "image: $GHCR_IMAGE" "$GH_WORKFLOW"
    check "espelho não referencia o host antigo da Gambi" \
        bash -c "! grep -q '$OLD_IMAGE' '$GH_WORKFLOW'"
    check "espelho não usa nenhum segredo" \
        bash -c "! grep -q 'secrets\\.' '$GH_WORKFLOW'"
    check "espelho não publica bundle (sem cccp package upload)" \
        bash -c "! grep -q 'cccp package upload' '$GH_WORKFLOW'"
    check "espelho não tem job deploy-site" \
        bash -c "! grep -qE '^[[:space:]]+deploy-site:' '$GH_WORKFLOW'"
    check "espelho não tem mecanismo de dispatch" \
        bash -c "! grep -qi 'repository_dispatch' '$GH_WORKFLOW'"
    check "espelho roda os checks (cccp check --strict)" \
        grep -q "cccp check --strict" "$GH_WORKFLOW"
    check "espelho roda o build do site" \
        grep -q "./build.sh" "$GH_WORKFLOW"
    check "espelho registra safe.directory pro git do contêiner" \
        grep -q 'git config --global --add safe.directory "$GITHUB_WORKSPACE"' "$GH_WORKFLOW"
    check "espelho não define NO_PROXY maiúsculo em env" \
        bash -c "! grep -q 'NO_PROXY' '$GH_WORKFLOW'"
fi

check "canônico ci.yml lê a imagem do GHCR" \
    grep -q "image: $GHCR_IMAGE" "$FJ_CI"
check "canônico dispatch.yml lê a imagem do GHCR" \
    grep -q "image: $GHCR_IMAGE" "$FJ_DISPATCH"
check "nenhum workflow da forja referencia o host antigo" \
    bash -c "! grep -rq '$OLD_IMAGE' .forgejo/workflows/"
check "publish segue exclusivo do canônico (deploy-site com upload)" \
    bash -c "grep -q 'deploy-site' '$FJ_CI' && grep -q 'cccp package upload site' '$FJ_CI'"
check "dispatch segue existindo só em casa" \
    bash -c "test -f '$FJ_DISPATCH' && grep -q 'repository_dispatch' '$FJ_DISPATCH'"

echo "================================================================="
echo "📊 Resultado: $PASS passaram, $FAIL falharam"
echo "================================================================="

if [ "$FAIL" -gt 0 ]; then
    exit 1
fi
echo "✅ Contrato do espelho íntegro."
