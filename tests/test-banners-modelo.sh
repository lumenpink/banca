#!/bin/sh
# Teste do modelo de banner (docs/dev/modelo-de-banner.md, GOST §9.3):
# - todo o verbete de data/projects.json tem banner 1200x630 e variante WebP;
# - nenhum banner excede 250 KB;
# - o gerador do modelo cobre todos os verbetes;
# - os geradores antigos estão aposentados (recusam executar).
set -eu
cd "$(dirname "$0")/.."

python3 - <<'PY'
import json, sys
from pathlib import Path
from PIL import Image

projects = json.loads(Path("data/projects.json").read_text())
gen = Path("scripts/gerar-banners-modelo.py").read_text()
fail = []
for p in projects:
    banner = Path("site") / p["banner"]
    if not banner.exists():
        fail.append(f"{p['name']}: banner em falta {banner}")
        continue
    with Image.open(banner) as im:
        if im.size != (1200, 630):
            fail.append(f"{p['name']}: {banner} é {im.size}, esperado (1200, 630)")
    if banner.stat().st_size > 250_000:
        fail.append(f"{p['name']}: {banner} pesa {banner.stat().st_size} bytes (>250 KB)")
    webp = banner.with_suffix(".webp")
    if not webp.exists():
        fail.append(f"{p['name']}: variante WebP em falta {webp}")
    if f'"{p["name"]}"' not in gen:
        fail.append(f"{p['name']}: fora do gerador do modelo")
if fail:
    print("\n".join(fail))
    sys.exit(1)
print(f"OK: {len(projects)} banners no modelo")
PY

for old in generate_card.py gerar-novos-banners.py process_all_banners.py; do
  if python3 "scripts/$old" >/dev/null 2>&1; then
    echo "FALHA: scripts/$old devia estar aposentado e recusar executar" >&2
    exit 1
  fi
  grep -q "APOSENTADO" "scripts/$old" || { echo "FALHA: scripts/$old sem marca de aposentadoria" >&2; exit 1; }
done
echo "OK: geradores antigos aposentados"
