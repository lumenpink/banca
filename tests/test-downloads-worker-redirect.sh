#!/usr/bin/env bash
# ==============================================================================
# 🧪 [TESTE] Redirect seletivo de /downloads/* no Worker (banca#123)
# ==============================================================================
# Contrato: docs/dev/worker-redirect-seletivo-123.md
# - Só arquivos sob canal (/downloads/<app>/(stable|nightly|stable-latest|
#   nightly-latest)/<arquivo>) redirecionam (302) para bucket.2lp.in.
# - Manifestos (catalog.json, <app>/index.json, <app>/nightly.json,
#   <app>/stable.json) e a vitrine (/downloads/, index.html) são servidos
#   como asset — vivem em site/downloads/, não no bucket.
# A lógica vive em src/worker.js (resolveRoute) e a suíte executável é
# tests/worker.test.mjs (node:test); este script é o ponto de entrada
# no formato da casa (tests/test-*.sh).
# Mutação (ph7): detetadas 3/3 — redirect total sem filtro de canal,
# canal nightly-latest fora da lista, limiar de segmentos 4→3 (esta
# última exigiu o caso da raiz de canal sem arquivo).
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

echo "================================================================="
echo "🧪 [TESTE] Redirect seletivo do Worker (banca#123)"
echo "================================================================="

if ! command -v node >/dev/null 2>&1; then
    echo "❌ FALHOU (node ausente no ambiente de teste)"
    exit 1
fi

if node --test tests/worker.test.mjs; then
    echo "🎉 Suíte do Worker verde (inclui o redirect seletivo do #123)."
else
    echo "💥 Suíte do Worker vermelha."
    exit 1
fi
