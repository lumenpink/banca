#!/usr/bin/env bash
# ==============================================================================
# 🧪 [TESTE] Contrato da CI no GitHub Actions (#80, estado final do #131)
# ==============================================================================
# Contrato permanente: docs/dev/ci-e-espelho-github.md
# - O .github/workflows/ci.yml é o ÚNICO workflow do repo e contém
#   SOMENTE os checks, com guarda de servidor, imagem do GHCR e
#   nenhum segredo. Publish, deploy e dispatch são do Kombinat.
# - .forgejo/workflows/ não existe (banca#131): o Actions da Gambi
#   foi desligado e os workflows da forja foram removidos.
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
echo "🧪 [TESTE] CI de checks no GitHub Actions (#80/#131)"
echo "================================================================="

check "workflow existe ($GH_WORKFLOW)" test -f "$GH_WORKFLOW"

if [ -f "$GH_WORKFLOW" ]; then
    check "guarda de servidor github.com presente" \
        grep -q "if: github.server_url == 'https://github.com'" "$GH_WORKFLOW"
    check "imagem do workflow é a do GHCR" \
        grep -q "image: $GHCR_IMAGE" "$GH_WORKFLOW"
    check "workflow não referencia o host antigo da Gambi" \
        bash -c "! grep -q '$OLD_IMAGE' '$GH_WORKFLOW'"
    check "workflow não usa nenhum segredo" \
        bash -c "! grep -q 'secrets\\.' '$GH_WORKFLOW'"
    check "workflow não publica bundle (sem cccp package upload)" \
        bash -c "! grep -q 'cccp package upload' '$GH_WORKFLOW'"
    check "workflow não tem job deploy-site" \
        bash -c "! grep -qE '^[[:space:]]+deploy-site:' '$GH_WORKFLOW'"
    check "workflow não tem mecanismo de dispatch" \
        bash -c "! grep -qi 'repository_dispatch' '$GH_WORKFLOW'"
    check "workflow roda os checks (cccp check --strict)" \
        grep -q "cccp check --strict" "$GH_WORKFLOW"
    check "workflow roda o build do site" \
        grep -q "./build.sh" "$GH_WORKFLOW"
    check "workflow registra safe.directory pro git do contêiner" \
        grep -q 'git config --global --add safe.directory "$GITHUB_WORKSPACE"' "$GH_WORKFLOW"
    check "workflow não define NO_PROXY maiúsculo em env" \
        bash -c "! grep -q 'NO_PROXY' '$GH_WORKFLOW'"
fi

check "não existe .forgejo/workflows/ci.yml (banca#131)" \
    bash -c "test ! -f '$FJ_CI'"
check "não existe .forgejo/workflows/dispatch.yml (banca#131)" \
    bash -c "test ! -f '$FJ_DISPATCH'"
check "não existe a pasta .forgejo/workflows" \
    bash -c "test ! -d .forgejo/workflows"
check "nenhum workflow referencia o host antigo da Gambi" \
    bash -c "! grep -rq '$OLD_IMAGE' .github/workflows/"
check "publish é do Kombinat (contrato aponta kombinat#77)" \
    grep -q "kombinat#77" docs/dev/ci-e-espelho-github.md
check "curadoria é do Kombinat (contrato aponta kombinat#78)" \
    grep -q "kombinat#78" docs/dev/ci-e-espelho-github.md

echo "================================================================="
echo "📊 Resultado: $PASS passaram, $FAIL falharam"
echo "================================================================="

if [ "$FAIL" -gt 0 ]; then
    exit 1
fi
echo "✅ Contrato do workflow íntegro."
