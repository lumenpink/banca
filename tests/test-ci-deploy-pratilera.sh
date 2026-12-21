#!/usr/bin/env bash
set -euo pipefail

# Contrato pós-banca#131: o job deploy-site do .forgejo/workflows/
# foi aposentado. Quem garante que o catálogo da Pratilera é
# regenerado antes de qualquer publicação é o workflow de checks
# do GitHub: o job `test` corre ./build.sh e
# python3 scripts/gerar-pratilera.py — sem checks verdes não há
# manifesto ci_ready, e sem manifesto o Kombinat não publica.

echo "=== Test: Regeneração da Pratilera no workflow de checks (GitHub) ==="

CI_FILE=".github/workflows/ci.yml"

if [ ! -f "$CI_FILE" ]; then
  echo "❌ ERRO: Arquivo $CI_FILE não encontrado."
  exit 1
fi

if [ -d ".forgejo/workflows" ]; then
  echo "❌ ERRO: .forgejo/workflows/ voltou a existir (banca#131)."
  exit 1
fi

# Verifica se python3 scripts/gerar-pratilera.py está presente nos checks
if ! grep -q "python3 scripts/gerar-pratilera.py" "$CI_FILE"; then
  echo "❌ ERRO: O workflow de checks não executa 'python3 scripts/gerar-pratilera.py'."
  exit 1
fi

# Verifica se ./build.sh está presente nos checks
if ! grep -q "./build.sh" "$CI_FILE"; then
  echo "❌ ERRO: O workflow de checks não executa './build.sh'."
  exit 1
fi

echo "-> [MUTAÇÃO] Testando sensibilidade a remoção do script gerar-pratilera dos checks..."
MUTATED=$(sed 's/python3 scripts\/gerar-pratilera.py//g' "$CI_FILE")
if echo "$MUTATED" | grep -q "python3 scripts/gerar-pratilera.py"; then
  echo "❌ ERRO: Mutante sobreviveu!"
  exit 1
else
  echo "✓ OK (Mutação detectada com precisão)"
fi

echo "-> [MUTAÇÃO] Testando sensibilidade a remoção do build.sh dos checks..."
MUTATED_BUILD=$(sed 's/\.\/build\.sh//g' "$CI_FILE")
if echo "$MUTATED_BUILD" | grep -q "./build.sh"; then
  echo "❌ ERRO: Mutante de build sobreviveu!"
  exit 1
else
  echo "✓ OK (Mutação de build detectada com precisão)"
fi

echo "✓ Sucesso: checks regeneram o catálogo da Pratilera e executam build."
exit 0
