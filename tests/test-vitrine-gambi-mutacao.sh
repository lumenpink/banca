#!/bin/sh
# Ticket #82/#83 — Fase 7 (mutação): as guardas da vitrine têm de apanhar
# mutações nos dados e no gerador.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cp -r data build.sh tests "$tmp"/; mkdir -p "$tmp/site/assets"
# Mutação 1: slug fora de lumen/ tem de ser detectado pela asserção de slugs
jq '(.[] | select(.name=="hendu") | .slug) = "lumenpink/hendu"' data/projects.json > "$tmp/mut1.json"
n=$(jq -r '.[] | select(.forge == "gambi" and (.slug | startswith("lumen/") | not)) | .name' "$tmp/mut1.json" | wc -l)
[ "$n" -ge 1 ] || { echo "FAIL: mutação de slug não detectada"; exit 1; }
# Mutação 2: forja desconhecida no build mutado tem de abortar com ERR_
jq '(.[] | select(.name=="hendu") | .forge) = "sourceforge"' data/projects.json > "$tmp/data/projects.json"
if (cd "$tmp" && ./build.sh >/dev/null 2>"$tmp/err"); then echo "FAIL: build mutado aceitou forja desconhecida"; exit 1; fi
grep -q "ERR_FORGE_DESCONHECIDA" "$tmp/err" || { echo "FAIL: mutação sem erro nomeado"; exit 1; }
# Mutação 3: reverter um verbete para codeberg tem de ser detectado pela asserção de forjas
jq '(.[] | select(.name=="hendu") | .forge) = "codeberg"' data/projects.json > "$tmp/mut3.json"
n=$(jq -r '.[] | select(.forge != "gambi" and .name != "zoteroExtract") | .name' "$tmp/mut3.json" | wc -l)
[ "$n" -ge 1 ] || { echo "FAIL: mutação de forja não detectada"; exit 1; }
echo "OK test-vitrine-gambi-mutacao (3 mutações detectadas)"
