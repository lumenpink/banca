#!/bin/sh
# Ticket #106 — Fase 7 (mutação): o rodapé tem de refletir o VERSION e o
# teste principal tem de apanhar regressões do selo/rodapé.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cp -r data build.sh tests VERSION "$tmp"/; mkdir -p "$tmp/site/assets"
# Mutação 1: VERSION muda -> rodapé muda
echo "9.9.9-mutante" > "$tmp/VERSION"
(cd "$tmp" && ./build.sh >/dev/null)
grep -q "Banca v9.9.9-mutante" "$tmp/site/index.html" || { echo "FAIL: rodapé não segue o VERSION"; exit 1; }
# Mutação 2: selo antigo reintroduzido -> test-vitrine-rodape tem de falhar
sed -i 's/NORMA GOST v3.2.0/NORMA GOST v1.1.0/' "$tmp/build.sh"
if (cd "$tmp" && ./tests/test-vitrine-rodape.sh >/dev/null 2>&1); then echo "FAIL: mutação do selo não detectada"; exit 1; fi
echo "OK test-vitrine-rodape-mutacao (2 mutações)"
