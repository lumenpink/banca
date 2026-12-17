#!/bin/sh
# Ticket #82/#83: vitrine aponta para a Gambi e forja desconhecida falha ruidoso.
set -eu
cd "$(dirname "$0")/.."
fail=0
# 1. Nenhum verbete autoral em forja antiga (exceto zoteroExtract, legado documentado)
n=$(jq -r '.[] | select(.forge != "gambi" and .name != "zoteroExtract") | .name' data/projects.json | wc -l)
[ "$n" -eq 0 ] || { echo "FAIL: $n verbetes fora da Gambi"; fail=1; }
# 2. Slugs da Gambi são lumen/<repo>
n=$(jq -r '.[] | select(.forge == "gambi" and (.slug | startswith("lumen/") | not)) | .name' data/projects.json | wc -l)
[ "$n" -eq 0 ] || { echo "FAIL: slugs fora de lumen/"; fail=1; }
# 3. HTML gerado não liga para codeberg/tildegit nos cartões autorais
./build.sh >/dev/null
if grep -o 'href="https://codeberg.org/[^"]*"' site/index.html | grep -v zotero >/dev/null; then echo "FAIL: href codeberg no HTML"; fail=1; fi
grep -q 'href="https://gambi.2lp.in/lumen/banca"' site/index.html || { echo "FAIL: sem href Gambi"; fail=1; }
# 4. Fail-fast: forja desconhecida aborta o build com erro nomeado
tmp=$(mktemp -d); cp -r data build.sh "$tmp"/ 2>/dev/null; mkdir -p "$tmp/site"
jq '.[0].forge = "forja-inventada"' data/projects.json > "$tmp/data/projects.json"
if (cd "$tmp" && ./build.sh >/dev/null 2>"$tmp/err"); then echo "FAIL: build aceitou forja desconhecida"; fail=1; fi
grep -q "ERR_FORGE_DESCONHECIDA" "$tmp/err" || { echo "FAIL: erro sem código ERR_FORGE_DESCONHECIDA"; fail=1; }
rm -rf "$tmp"
[ "$fail" -eq 0 ] && echo "OK test-vitrine-gambi"
exit $fail
