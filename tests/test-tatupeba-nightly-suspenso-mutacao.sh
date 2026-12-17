#!/bin/sh
# Ticket #102 — Fase 7 (mutação): o teste da suspensão do nightly do
# tatupeba tem de apanhar as regressões quando reintroduzidas.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/site/downloads"
cp -r scripts tests "$tmp"/
cp -r site/install "$tmp/site"/
cp site/install.sh "$tmp/site"/
cp site/downloads/index.html "$tmp/site/downloads"/

run_test() { (cd "$tmp" && sh ./tests/test-tatupeba-nightly-suspenso.sh >/dev/null 2>&1); }

# Estado são: o teste passa na cópia
run_test || { echo "FAIL: teste não passa no estado são"; exit 1; }

# Mutação 1: tatupeba sai da lista de suspensão e os instaladores regeneram
sed -i 's/NIGHTLY_SUSPENDED_APPS=("tatupeba")/NIGHTLY_SUSPENDED_APPS=("")/' "$tmp/scripts/gerar-instaladores.sh"
grep -q 'NIGHTLY_SUSPENDED_APPS=("")' "$tmp/scripts/gerar-instaladores.sh" || { echo "FAIL: mutação 1 não aplicada"; exit 1; }
(cd "$tmp" && bash scripts/gerar-instaladores.sh >/dev/null 2>&1)
if run_test; then echo "FAIL: mutação 1 (lista de suspensão) não detectada"; exit 1; fi

# Repõe o estado são
cp scripts/gerar-instaladores.sh "$tmp/scripts/gerar-instaladores.sh"
cp site/install/tatupeba-nightly "$tmp/site/install/tatupeba-nightly"
cp site/install.sh "$tmp/site/install.sh"
run_test || { echo "FAIL: reposição do estado são falhou"; exit 1; }

# Mutação 2: a flag nightly_suspended some da página de downloads
sed -i 's/nightly_suspended: true/nightly_suspended: false/' "$tmp/site/downloads/index.html"
if run_test; then echo "FAIL: mutação 2 (flag da página) não detectada"; exit 1; fi
cp site/downloads/index.html "$tmp/site/downloads/index.html"

# Mutação 3: o stub do tatupeba-nightly volta a conter nightly-latest
printf '\n# nightly-latest\n' >> "$tmp/site/install/tatupeba-nightly"
if run_test; then echo "FAIL: mutação 3 (stub poluído) não detectada"; exit 1; fi

echo "🎉 Mutação: 3/3 mutações detectadas pelo test-tatupeba-nightly-suspenso"
