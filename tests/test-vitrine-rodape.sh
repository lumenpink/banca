#!/bin/sh
# Ticket #106: rodapé canónico de 2 linhas + selo GOST vigente.
set -eu
cd "$(dirname "$0")/.."
./build.sh >/dev/null
grep -q "Orgulhosamente produzido por uma <a href=\"https://travesti.2lp.in/pt/\"" site/index.html || { echo "FAIL linha 1"; exit 1; }
grep -q "Banca v$(cat VERSION)" site/index.html || { echo "FAIL linha 2 versão"; exit 1; }
grep -q "Brasil 🇧🇷" site/index.html || { echo "FAIL linha 2 Brasil"; exit 1; }
grep -q "DISTRIBUIDORA INDEPENDENTE" site/index.html && { echo "FAIL carimbo presente"; exit 1; }
grep -q "Projetos mantidos no Codeberg" site/index.html && { echo "FAIL parágrafo forjas presente"; exit 1; }
grep -q "NORMA GOST v3.2.0" site/index.html || { echo "FAIL selo GOST"; exit 1; }
grep -q "NORMA GOST v1.1.0" site/index.html && { echo "FAIL selo antigo"; exit 1; }
echo "OK test-vitrine-rodape"
