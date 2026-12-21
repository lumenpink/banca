#!/usr/bin/env bash
# ==============================================================================
# 🧪 [TESTE] Contrato da CI no GitHub Actions (#80, estado final do #131)
# ==============================================================================
# Contrato permanente: docs/dev/ci-e-espelho-github.md
# - O .github/workflows/ci.yml é o ÚNICO workflow do repo: checks
#   (guarda de servidor, imagem do GHCR, nenhum segredo), o job
#   publish (bundle + descritor na release latest) e o job final
#   notify (ci_ready pro Gossnab, OIDC, endereço/audiência por
#   variável do repo — sem variável, pula como verde). Deploy e
#   curadoria são do Kombinat.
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

if [ -f "$GH_WORKFLOW" ]; then
    check "workflow tem job publish (bundle + descritor)" \
        grep -qE '^[[:space:]]+publish:' "$GH_WORKFLOW"
    check "workflow tem job final notify (ci_ready)" \
        grep -qE '^[[:space:]]+notify:' "$GH_WORKFLOW"
    check "notify lê o Gossnab de variável do repo (GOSSNAB_URL)" \
        grep -q 'vars.GOSSNAB_URL' "$GH_WORKFLOW"
    check "notify lê a audiência de variável do repo (GOSSNAB_AUDIENCE)" \
        grep -q 'vars.GOSSNAB_AUDIENCE' "$GH_WORKFLOW"
    check "notify pula como verde sem as variáveis" \
        grep -q "vars.GOSSNAB_URL != ''" "$GH_WORKFLOW"
    check "workflow não hardcoda o endereço do Gossnab" \
        bash -c "! grep -q 'gossnab\.2lp\.in' '$GH_WORKFLOW'"
    check "bundle carrega a árvore site/" \
        grep -q 'site/' "$GH_WORKFLOW"
    check "bundle carrega o módulo do Worker (src/worker.js)" \
        grep -q 'cp src/worker.js bundle-src/src/worker.js' "$GH_WORKFLOW"
    check "bundle carrega o wrangler.jsonc" \
        grep -q 'cp wrangler.jsonc bundle-src/wrangler.jsonc' "$GH_WORKFLOW"
    check "workflow emite descritor e manifesto ci_ready" \
        bash -c "grep -q 'ci-manifest.json' '$GH_WORKFLOW'"
    check "notify autentica por OIDC (id-token)" \
        grep -q 'id-token: write' "$GH_WORKFLOW"
    # Classe de erro do run 50892588107: job que usa `gh` sem
    # checkout morre com "fatal: not a git repository" — o gh
    # precisa de GH_REPO (ou --repo) declarado no job.
    # Mutação dirigida (ph7, banca#131): remover a linha GH_REPO
    # e trocá-la pelo repo em literal matam exatamente a terceira
    # verificação abaixo (33/34 nos dois mutantes).
    check "notify não faz checkout (job leve, só artefatos)" \
        bash -c "! awk '/^  notify:/{f=1} f{print}' '$GH_WORKFLOW' | grep -q 'actions/checkout'"
    check "notify usa gh (publica o manifesto na release)" \
        bash -c "awk '/^  notify:/{f=1} f{print}' '$GH_WORKFLOW' | grep -q 'gh release'"
    check "notify declara GH_REPO pro gh (sem contexto de git)" \
        bash -c "awk '/^  notify:/{f=1} f{print}' '$GH_WORKFLOW' | grep -qE 'GH_REPO:[[:space:]]*\\\$\\{\\{ github.repository \\}\\}' || awk '/^  notify:/{f=1} f{print}' '$GH_WORKFLOW' | grep -q 'gh release.*--repo'"
    check "publish só roda em push na main" \
        grep -q "github.ref == 'refs/heads/main'" "$GH_WORKFLOW"
    # Classe de erro do run 50894305879: release `latest` draft —
    # asset de draft não é descarregável pela URL pública
    # (releases/download/latest/... = 404), a tag não se resolve
    # e a delivery do Kombinat morre em silêncio com a ponta
    # congelada. Todo o passo que cria ou usa a release tem de a
    # promover a publicada, de forma idempotente (contrato em
    # docs/dev/ci-e-espelho-github.md).
    # Mutação dirigida (ph7, banca#131): remover a promoção do
    # publish mata a 2ª verificação; trocar --draft=false por
    # --draft=true no notify mata a 1ª e a 3ª; remover a promoção
    # do notify mata a 3ª — 3/3 mortos.
    check "workflow nunca cria release draft (--draft solto ou =true)" \
        bash -c "! grep -qE -- '--draft(=true|[[:space:]]|\$)' '$GH_WORKFLOW'"
    check "publish promove a release latest a publicada (--draft=false)" \
        bash -c "awk '/^  publish:/{f=1} /^  notify:/{f=0} f{print}' '$GH_WORKFLOW' | grep -q 'gh release edit latest --draft=false'"
    check "notify promove a release latest a publicada (--draft=false)" \
        bash -c "awk '/^  notify:/{f=1} f{print}' '$GH_WORKFLOW' | grep -q 'gh release edit latest --draft=false'"
    # Classe de erro do tulipa-infra#266: release `latest` marcada
    # pre-release — o caminho releases/latest/download/<asset>,
    # que o Kombinat monta pra buscar o manifesto, só resolve
    # releases estáveis e responde 404; a delivery morre na
    # leitura do manifesto (ERR_SITE_MANIFEST_UNREACHABLE). A
    # marca nasceu nos próprios jobs, que criavam a release com
    # `gh release create latest --prerelease`. Regra: nunca criar
    # com --prerelease e promover com --prerelease=false junto do
    # --draft=false, idempotente (contrato em
    # docs/dev/ci-e-espelho-github.md).
    # Mutação dirigida (ph7, banca#131): repor --prerelease no
    # create mata a 1ª verificação; remover --prerelease=false do
    # edit do publish mata a 2ª; remover do notify mata a 3ª —
    # 3/3 mortos.
    check "workflow nunca cria release pre-release (--prerelease solto ou =true)" \
        bash -c "! grep -qE -- '--prerelease(=true|[[:space:]]|\\$)' '$GH_WORKFLOW'"
    check "publish promove a release latest a não-pre-release (--prerelease=false)" \
        bash -c "awk '/^  publish:/{f=1} /^  notify:/{f=0} f{print}' '$GH_WORKFLOW' | grep -q 'gh release edit latest --draft=false --prerelease=false'"
    check "notify promove a release latest a não-pre-release (--prerelease=false)" \
        bash -c "awk '/^  notify:/{f=1} f{print}' '$GH_WORKFLOW' | grep -q 'gh release edit latest --draft=false --prerelease=false'"
fi

check "delivery.toml declara o manifest_url do ci_ready" \
    grep -q 'manifest_url' .gost/delivery.toml
check "curadoria é do Kombinat (contrato aponta kombinat#78)" \
    grep -q "kombinat#78" docs/dev/ci-e-espelho-github.md

echo "================================================================="
echo "📊 Resultado: $PASS passaram, $FAIL falharam"
echo "================================================================="

if [ "$FAIL" -gt 0 ]; then
    exit 1
fi
echo "✅ Contrato do workflow íntegro."
