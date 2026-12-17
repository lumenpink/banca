#!/bin/sh
# Tranche 3 — Fase 7 (mutação): o teste principal tem de apanhar
# regressões de contraste e de caixinhas quando reintroduzidas.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cp -r data build.sh tests site "$tmp"/
# Mutação 1: rosa antigo de volta ao filtro ativo -> teste tem de falhar
sed -i 's/background: var(--pink-strong);/background: var(--pink);/' "$tmp/build.sh"
if (cd "$tmp" && sh ./tests/test-usabilidade.sh >/dev/null 2>&1); then
  echo "FAIL: mutação de contraste não detectada"; exit 1
fi
cp build.sh "$tmp/build.sh"
# Mutação 2: badge de forja de volta ao HTML gerado -> teste tem de falhar
sed -i 's|zine-header|zine-header><span class="badge forge-badge">gambi</span>|' "$tmp/site/index.html"
grep -q "forge-badge" "$tmp/site/index.html" || { echo "FAIL: mutação 2 não aplicada"; exit 1; }
if (cd "$tmp" && sh ./tests/test-usabilidade.sh >/dev/null 2>&1); then
  echo "FAIL: mutação de caixinha não detectada"; exit 1
fi
echo "OK test-usabilidade-mutacao (2 mutações)"
