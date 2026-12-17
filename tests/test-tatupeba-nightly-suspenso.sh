#!/bin/sh
# Ticket #102 — Suspensão temporária do nightly do tatupeba.
# O manifesto/alias nightly-latest do tatupeba está inexistente (404);
# nenhuma superfície gerada da Banca pode oferecê-lo. Os nightlies dos
# outros apps têm de continuar intactos. Ver docs/dev/tatupeba-nightly-suspenso-102.md
set -eu
cd "$(dirname "$0")/.."

FAIL=0
check() { # desc, comando...
  desc="$1"; shift
  if "$@" >/dev/null 2>&1; then echo "ok - $desc"; else echo "FAIL - $desc"; FAIL=1; fi
}
check_not() { desc="$1"; shift; if "$@" >/dev/null 2>&1; then echo "FAIL - $desc"; FAIL=1; else echo "ok - $desc"; fi }

# 1. O gerador declara a lista de suspensão apontando para o #102
check "gerador declara NIGHTLY_SUSPENDED_APPS com tatupeba" \
  grep -q 'NIGHTLY_SUSPENDED_APPS=("tatupeba")' scripts/gerar-instaladores.sh
check "gerador referencia o ticket #102" \
  grep -q 'banca#102' scripts/gerar-instaladores.sh

# 2. O instalador nightly do tatupeba é um aviso de indisponibilidade
check "tatupeba-nightly existe" test -f site/install/tatupeba-nightly
check "tatupeba-nightly anuncia indisponibilidade" \
  grep -qi 'indispon' site/install/tatupeba-nightly
check "tatupeba-nightly referencia o #102" \
  grep -q '102' site/install/tatupeba-nightly
check_not "tatupeba-nightly NÃO contém lógica nightly-latest" \
  grep -q 'nightly-latest' site/install/tatupeba-nightly

# 3. O instalador genérico recusa tatupeba --nightly
check "install.sh guarda tatupeba+nightly" \
  grep -q 'APP" = "tatupeba"' site/install.sh

# 4. Os nightlies dos outros apps continuam intactos
for app in cccp mandu lauda kvant mocambo; do
  check "instalador nightly de $app intacto (nightly-latest presente)" \
    grep -q 'nightly-latest' "site/install/${app}-nightly"
done

# 5. O instalador estável do tatupeba continua intacto
check "instalador estável do tatupeba intacto" \
  grep -q 'CHANNEL="stable"' site/install/tatupeba

# 6. A página de downloads suspende o nightly do tatupeba — e só o dele
check "downloads/index.html marca nightly_suspended no tatupeba" \
  grep -q 'nightly_suspended: true' site/downloads/index.html
check "downloads/index.html referencia o #102" \
  grep -q 'banca#102' site/downloads/index.html
count=$(grep -c 'nightly_suspended: true' site/downloads/index.html || true)
if [ "$count" = "1" ]; then echo "ok - só um app com nightly_suspended"; else echo "FAIL - nightly_suspended aparece $count vezes (esperado 1)"; FAIL=1; fi

if [ "$FAIL" -ne 0 ]; then echo "❌ test-tatupeba-nightly-suspenso FALHOU"; exit 1; fi
echo "🎉 test-tatupeba-nightly-suspenso passou"
