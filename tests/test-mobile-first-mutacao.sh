#!/bin/sh
# Ticket #120 — Fase 7 (mutação): o teste mobile-first tem de apanhar
# as regressões que motivaram a frente quando reintroduzidas.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cp -r data build.sh tests site "$tmp"/

# Mutação 1: grelha volta ao minmax(340px) nu -> teste tem de falhar
sed -i 's/minmax(min(340px, 100%), 1fr)/minmax(340px, 1fr)/' "$tmp/build.sh"
grep -q 'minmax(340px, 1fr)' "$tmp/build.sh" || { echo "FAIL: mutação 1 não aplicada"; exit 1; }
(cd "$tmp" && ./build.sh >/dev/null 2>&1)
if (cd "$tmp" && sh ./tests/test-mobile-first.sh >/dev/null 2>&1); then
  echo "FAIL: mutação da grelha não detectada"; exit 1
fi
cp build.sh "$tmp/build.sh"

# Mutação 2: busca volta a ter min-width:260px na base -> teste tem de falhar
sed -i 's/\.search-box {\n      flex: 1 1 auto;/X/' "$tmp/build.sh"
python3 - "$tmp/build.sh" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
base, sep, rest = s.partition('@media (min-width: 640px)')
assert 'min-width: 0;' in base
base = base.replace('min-width: 0;', 'min-width: 260px;', 1)
open(p, 'w').write(base + sep + rest)
PY
(cd "$tmp" && ./build.sh >/dev/null 2>&1)
if (cd "$tmp" && sh ./tests/test-mobile-first.sh >/dev/null 2>&1); then
  echo "FAIL: mutação da busca não detectada"; exit 1
fi
cp build.sh "$tmp/build.sh"

# Mutação 3: breakpoint min-width removido -> teste tem de falhar
sed -i 's/@media (min-width: 640px)/@media (min-width: 64000px)/' "$tmp/build.sh"
(cd "$tmp" && ./build.sh >/dev/null 2>&1)
if (cd "$tmp" && sh ./tests/test-mobile-first.sh >/dev/null 2>&1); then
  echo "FAIL: mutação do breakpoint não detectada"; exit 1
fi

echo "OK test-mobile-first-mutacao (3 mutações)"
