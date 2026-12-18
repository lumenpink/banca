#!/bin/sh
# Ticket #102 — Suspensão temporária do nightly do tatupeba: REVERTIDA
# pelo banca#123 em 2026-12-18 (gossnab#103 corrigido, entrega completada,
# nightly.json do canal v1 a responder 200 e aliases nightly-latest
# restaurados). Este teste guarda o estado REVERTIDO: nenhuma superfície
# da Banca pode voltar a suspender o nightly do tatupeba sem decisão
# nova. Ver docs/dev/tatupeba-nightly-suspenso-102.md
set -eu
cd "$(dirname "$0")/.."

FAIL=0
check() { # desc, comando...
  desc="$1"; shift
  if "$@" >/dev/null 2>&1; then echo "ok - $desc"; else echo "FAIL - $desc"; FAIL=1; fi
}
check_not() { desc="$1"; shift; if "$@" >/dev/null 2>&1; then echo "FAIL - $desc"; FAIL=1; else echo "ok - $desc"; fi }

# 1. O gerador NÃO lista o tatupeba como suspenso
check_not "gerador sem tatupeba em NIGHTLY_SUSPENDED_APPS" \
  grep -q 'NIGHTLY_SUSPENDED_APPS=("tatupeba")' scripts/gerar-instaladores.sh
check "gerador declara NIGHTLY_SUSPENDED_APPS vazio" \
  grep -q 'NIGHTLY_SUSPENDED_APPS=()' scripts/gerar-instaladores.sh

# 2. O instalador nightly do tatupeba é um instalador a sério
check "tatupeba-nightly existe" test -f site/install/tatupeba-nightly
check "tatupeba-nightly contém lógica nightly-latest" \
  grep -q 'nightly-latest' site/install/tatupeba-nightly
check_not "tatupeba-nightly NÃO anuncia indisponibilidade" \
  grep -qi 'indispon' site/install/tatupeba-nightly

# 3. O instalador genérico NÃO recusa tatupeba --nightly
check_not "install.sh sem guarda tatupeba+nightly" \
  grep -q 'APP" = "tatupeba"' site/install.sh

# 4. Os nightlies dos outros apps continuam intactos
for app in cccp mandu lauda kvant mocambo; do
  check "instalador nightly de $app intacto (nightly-latest presente)" \
    grep -q 'nightly-latest' "site/install/${app}-nightly"
done

# 5. O instalador estável do tatupeba continua intacto
check "instalador estável do tatupeba intacto" \
  grep -q 'CHANNEL="stable"' site/install/tatupeba

# 6. A página de downloads não suspende nightly de nenhum app
check_not "downloads/index.html sem nightly_suspended: true" \
  grep -q 'nightly_suspended: true' site/downloads/index.html

if [ "$FAIL" -ne 0 ]; then echo "❌ test-tatupeba-nightly-suspenso (reversão) FALHOU"; exit 1; fi
echo "🎉 test-tatupeba-nightly-suspenso (reversão) passou"
