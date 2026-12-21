#!/bin/sh
# Ticket #130 — Fase 7 (mutação): o teste da semente tem de apanhar a
# regressão (pacote antigo) quando reintroduzida, em cópias temporárias.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/scripts" "$tmp/tests"
cp scripts/gerar-pratilera.py scripts/gerar-icone-oficial.py "$tmp/scripts/"
cp tests/test-pratilera-semente-130.sh "$tmp/tests/"

# Mutação 1: a chave volta ao pacote antigo -> teste tem de falhar
sed -i 's/"in.twolp.lacraia": {/"in.twolp.lacraia.app": {/' "$tmp/scripts/gerar-pratilera.py"
grep -q '"in.twolp.lacraia.app": {' "$tmp/scripts/gerar-pratilera.py" || { echo "FAIL: mutação 1 não aplicada"; exit 1; }
if (cd "$tmp" && sh ./tests/test-pratilera-semente-130.sh >/dev/null 2>&1); then
  echo "FAIL: mutação 1 (chave antiga) não detectada"; exit 1
fi
cp scripts/gerar-pratilera.py "$tmp/scripts/gerar-pratilera.py"

# Mutação 2: version_code volta a 1 -> teste tem de falhar
sed -i 's/"version_code": 362,/"version_code": 1,/' "$tmp/scripts/gerar-pratilera.py"
grep -q '"version_code": 1,' "$tmp/scripts/gerar-pratilera.py" || { echo "FAIL: mutação 2 não aplicada"; exit 1; }
if (cd "$tmp" && sh ./tests/test-pratilera-semente-130.sh >/dev/null 2>&1); then
  echo "FAIL: mutação 2 (version_code) não detectada"; exit 1
fi
cp scripts/gerar-pratilera.py "$tmp/scripts/gerar-pratilera.py"

# Mutação 3: o gerador de ícone volta a gravar o nome antigo -> teste tem de falhar
sed -i 's/in.twolp.lacraia.png/in.twolp.lacraia.app.png/' "$tmp/scripts/gerar-icone-oficial.py"
grep -q 'in.twolp.lacraia.app.png' "$tmp/scripts/gerar-icone-oficial.py" || { echo "FAIL: mutação 3 não aplicada"; exit 1; }
if (cd "$tmp" && sh ./tests/test-pratilera-semente-130.sh >/dev/null 2>&1); then
  echo "FAIL: mutação 3 (ícone antigo) não detectada"; exit 1
fi

echo "OK (mutação 3/3: chave antiga, version_code e ícone antigo detectados)"
